import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../models/release_info.dart';
import '../services/apk_downloader.dart';
import '../services/apk_installer.dart';
import '../services/download_source.dart';
import '../services/storage_service.dart';
import '../services/update_service.dart';
import '../utils/semver.dart';

enum UpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  verifying,
  readyToInstall,
  needPermission,
  installing,
  error,
}

/// 检查更新状态机：检查 → 下载 → 校验 → 引导安装。
///
/// 普通应用无法静默安装，[install] 只是拉起系统安装器。
class UpdateController extends ChangeNotifier {
  UpdateController({
    UpdateService? service,
    ApkInstaller? installer,
    StorageService? storage,
    List<DownloadSource>? downloadSources,
    this.downloadTuning = const DownloadTuning(),
  }) : _service = service ?? UpdateService(),
       _installer = installer ?? const ApkInstaller(),
       _storage = storage ?? StorageService.instance,
       _downloadSources = downloadSources;

  static const String _storageKey = 'pomodoro.update.v1';
  static const String _releasePage =
      'https://github.com/1411430556/Pomodoro-clock/releases/latest';
  static const Duration _autoCheckInterval = Duration(hours: 24);

  final UpdateService _service;
  final ApkInstaller _installer;
  final StorageService _storage;

  /// 空表示使用内置默认线路；可在构造时注入自定义列表用于扩展
  final List<DownloadSource>? _downloadSources;
  final DownloadTuning downloadTuning;

  UpdatePhase _phase = UpdatePhase.idle;
  ReleaseInfo? _release;
  ReleaseAsset? _asset;
  double _progress = 0;
  int _lastPercent = -1;
  int _lastProgressAt = 0;
  double _downloadSpeed = 0;
  int _downloadedBytes = 0;
  int _downloadTotalBytes = 0;
  String _downloadSourceName = '';
  String? _errorMessage;
  DateTime? _retryAt;
  String? _apkPath;
  bool _hasUnseenUpdate = false;
  String? _justUpdatedVersion;

  String _currentVersionName = '';
  int _currentVersionCode = 0;
  String _packageName = '';

  Map<String, dynamic> _state = {};
  Future<void>? _initFuture;
  bool _disposed = false;

  UpdatePhase get phase => _phase;

  ReleaseInfo? get release => _release;

  ReleaseAsset? get asset => _asset;

  double get progress => _progress;

  /// 当前使用的下载线路名称，选择线路阶段为空
  String get downloadSourceName => _downloadSourceName;

  /// 滑动窗口内的瞬时下载速度（字节/秒）
  double get downloadSpeed => _downloadSpeed;

  int get downloadedBytes => _downloadedBytes;

  int get downloadTotalBytes => _downloadTotalBytes;

  String? get errorMessage => _errorMessage;

  DateTime? get retryAt => _retryAt;

  bool get hasUnseenUpdate => _hasUnseenUpdate;

  bool get hasApk => _apkPath != null;

  String get currentVersionName => _currentVersionName;

  int get currentVersionCode => _currentVersionCode;

  String get releasesPage => _releasePage;

  /// 安装完成后的首次启动会返回新版本号，取一次即清空
  String? takeJustUpdated() {
    final value = _justUpdatedVersion;
    _justUpdatedVersion = null;
    return value;
  }

  Future<void> initialize() => _initFuture ??= _doInitialize();

  Future<void> _doInitialize() async {
    try {
      final info = await PackageInfo.fromPlatform();
      _currentVersionName = info.version;
      _currentVersionCode = int.tryParse(info.buildNumber) ?? 0;
      _packageName = info.packageName;
    } catch (_) {
      // 读不到版本时只影响展示，检查更新会提示版本号异常
    }

    _state = _storage.readJson(_storageKey) ?? <String, dynamic>{};

    final pending = _state['pendingVersion'] as String?;
    if (pending != null) {
      if (pending == _currentVersionName) {
        _justUpdatedVersion = pending;
      }
      _state.remove('pendingVersion');
      await _persist();
    }

    await _cleanOldFiles();
    _notify();
  }

  /// 启动时静默检查：24 小时内只请求一次，失败不打扰用户
  Future<void> autoCheck() async {
    await initialize();
    if (_disposed || _phase != UpdatePhase.idle) return;

    final last = (_state['lastCheckAt'] as num?)?.toInt() ?? 0;
    final elapsed = DateTime.now().millisecondsSinceEpoch - last;
    if (elapsed < _autoCheckInterval.inMilliseconds) return;
    await check(silent: true);
  }

  /// 手动或静默检查。静默检查失败时保持 idle，不显示错误
  Future<void> check({bool silent = false}) async {
    if (_disposed) return;
    switch (_phase) {
      case UpdatePhase.checking:
      case UpdatePhase.downloading:
      case UpdatePhase.verifying:
      case UpdatePhase.readyToInstall:
      case UpdatePhase.installing:
        return;
      default:
        break;
    }

    // 先切到 checking 再 await，避免连点两次时并发发出两个请求
    _phase = UpdatePhase.checking;
    _errorMessage = null;
    _retryAt = null;
    _notify();

    await initialize();
    if (_disposed) return;

    try {
      final result = await _service.fetchLatest(
        // 手动检查不带上一次的 ETag，无条件拿完整响应，避免 304 复用上一次的无更新结果；
        // 静默检查仍用 ETag 省配额
        etag: silent ? _state['etag'] as String? : null,
      );
      final now = DateTime.now().millisecondsSinceEpoch;
      _state['lastCheckAt'] = now;

      if (result.notModified) {
        final cached = _readCachedRelease();
        if (cached == null) {
          // 缓存丢失时去掉 ETag 重新请求一次
          _state.remove('etag');
          await _persist();
          _phase = UpdatePhase.idle;
          _notify();
          return await check(silent: silent);
        }
        _release = cached;
      } else {
        _release = result.release;
        if (result.etag != null) _state['etag'] = result.etag;
        if (result.release != null) {
          _state['latest'] = result.release!.toJson();
        }
        _state['fetchedAt'] = now;
      }
      await _persist();

      final remote = _release == null
          ? null
          : SemVersion.tryParse(_release!.version);
      final local = SemVersion.tryParse(_currentVersionName);
      if (remote == null || local == null) {
        throw const UpdateException(
          UpdateErrorKind.badPayload,
          '版本号格式异常，暂时无法比较',
        );
      }

      if (remote > local) {
        _asset = _release!.pickApk();
        _phase = UpdatePhase.available;
        // 同一版本用户已经看过就不再亮红点，手动重查也不重复提醒
        if (_state['dismissedVersion'] != _release!.version) {
          _hasUnseenUpdate = true;
        }
      } else {
        _phase = UpdatePhase.upToDate;
        _hasUnseenUpdate = false;
      }
    } on UpdateException catch (error) {
      if (silent) {
        _phase = UpdatePhase.idle;
      } else {
        _phase = UpdatePhase.error;
        _errorMessage = _describe(error);
        _retryAt = error.retryAt;
      }
    } catch (_) {
      if (silent) {
        _phase = UpdatePhase.idle;
      } else {
        _phase = UpdatePhase.error;
        _errorMessage = '检查更新失败，请稍后重试';
      }
    }
    _notify();
  }

  Future<void> download() async {
    final asset = _asset;
    if (asset == null || _disposed) return;

    _phase = UpdatePhase.downloading;
    _progress = 0;
    _lastPercent = -1;
    _lastProgressAt = 0;
    _downloadSpeed = 0;
    _downloadedBytes = 0;
    _downloadTotalBytes = 0;
    _downloadSourceName = '';
    _errorMessage = null;
    _notify();

    File? file;
    Object? lastError;
    for (var attempt = 0; attempt < 3; attempt++) {
      if (_disposed) return;
      ApkDownloader? downloader;
      try {
        final root = await getTemporaryDirectory();
        final directory = Directory('${root.path}/pomodoro_update');
        downloader = ApkDownloader(
          directory: directory,
          sources: _downloadSources,
          tuning: downloadTuning,
        );
        file = await downloader.download(asset, onProgress: _onProgress);
        break;
      } catch (error) {
        lastError = error;
        if (attempt < 2) {
          await Future<void>.delayed(Duration(seconds: attempt + 1));
        }
      } finally {
        downloader?.dispose();
      }
    }

    if (file == null) {
      _phase = UpdatePhase.error;
      _errorMessage = lastError is DownloadException
          ? lastError.message
          : '下载失败，请检查网络后重试';
      _progress = 0;
      _notify();
      return;
    }

    _phase = UpdatePhase.verifying;
    _notify();

    final info = await _installer.inspect(file.path);
    final problem = _validate(info);
    if (problem != null) {
      try {
        await file.delete();
      } catch (_) {
        // 删不掉也不影响，下次下载会覆盖
      }
      _apkPath = null;
      _phase = UpdatePhase.error;
      _errorMessage = problem;
      _notify();
      return;
    }

    _apkPath = file.path;
    _phase = UpdatePhase.readyToInstall;
    _notify();
  }

  /// 拉起系统安装器；未授权时切到 needPermission 由界面引导
  Future<void> install() async {
    final path = _apkPath;
    if (path == null || _disposed) return;

    // 缓存目录可能被系统清理，缺失时回到可重新下载的状态
    if (!await File(path).exists()) {
      _apkPath = null;
      _phase = UpdatePhase.error;
      _errorMessage = '安装包已被清理，请重新下载';
      _notify();
      return;
    }

    final allowed = await _installer.canInstall();
    if (!allowed) {
      _phase = UpdatePhase.needPermission;
      _notify();
      return;
    }

    final version = _release?.version;
    if (version != null) {
      _state['pendingVersion'] = version;
      await _persist();
    }

    _phase = UpdatePhase.installing;
    _notify();
    try {
      await _installer.install(path);
    } on PlatformException catch (error) {
      _state.remove('pendingVersion');
      await _persist();
      _phase = UpdatePhase.error;
      _errorMessage = error.message ?? '无法启动安装器';
    } catch (_) {
      _state.remove('pendingVersion');
      await _persist();
      _phase = UpdatePhase.error;
      _errorMessage = '无法启动安装器';
    }
    if (_phase == UpdatePhase.installing) {
      // 系统安装器已经打开，回到可再次点击的状态；进程可能在安装完成后被系统结束
      _phase = UpdatePhase.readyToInstall;
    }
    _notify();
  }

  Future<void> openInstallSettings() async {
    try {
      await _installer.openInstallSettings();
    } catch (_) {
      // 打不开设置页时由界面提示手动开启
    }
  }

  /// 用户打开更新弹层后清除红点，并记下已忽略的版本
  void markSeen() {
    _hasUnseenUpdate = false;
    final version = _release?.version;
    if (version != null) {
      _state['dismissedVersion'] = version;
      _persist();
    }
    _notify();
  }

  void _onProgress(DownloadProgress value) {
    final percent = (value.fraction * 100).floor();
    final now = DateTime.now().millisecondsSinceEpoch;
    // 百分比变化或距上次刷新超过 300ms 才重建界面，兼顾流畅与开销
    if (percent == _lastPercent && now - _lastProgressAt < 300) return;
    _lastPercent = percent;
    _lastProgressAt = now;
    _progress = value.fraction;
    _downloadSourceName = value.source.name;
    _downloadSpeed = value.bytesPerSecond;
    _downloadedBytes = value.received;
    _downloadTotalBytes = value.total;
    _notify();
  }

  ReleaseInfo? _readCachedRelease() {
    final cached = _state['latest'];
    if (cached is! Map) return null;
    return ReleaseInfo.fromJson(cached.cast<String, dynamic>());
  }

  String? _validate(ApkInfo? info) {
    if (info == null) return '安装包读取失败，请重新下载';
    if (_packageName.isNotEmpty && info.packageName != _packageName) {
      return '安装包包名不匹配，已拒绝安装';
    }
    if (!info.sameSigner) {
      return '安装包签名与当前应用不一致，已拒绝安装';
    }
    if (info.versionCode <= _currentVersionCode) {
      return '安装包版本不高于当前版本，已拒绝安装';
    }
    return null;
  }

  String _describe(UpdateException error) {
    final retryAt = error.retryAt;
    if (error.kind == UpdateErrorKind.rateLimited && retryAt != null) {
      final hh = retryAt.hour.toString().padLeft(2, '0');
      final mm = retryAt.minute.toString().padLeft(2, '0');
      return '${error.message}（$hh:$mm 后可再试）';
    }
    return error.message;
  }

  /// 缓存目录里的旧安装包最多留 7 天
  Future<void> _cleanOldFiles() async {
    try {
      final root = await getTemporaryDirectory();
      final directory = Directory('${root.path}/pomodoro_update');
      if (!await directory.exists()) return;
      final now = DateTime.now();
      await for (final entity in directory.list()) {
        if (entity is! File) continue;
        final modified = (await entity.stat()).modified;
        if (now.difference(modified) > const Duration(days: 7)) {
          await entity.delete();
        }
      }
    } catch (_) {
      // 清理失败不影响主流程
    }
  }

  Future<void> _persist() async {
    await _storage.writeJson(_storageKey, _state);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _service.dispose();
    super.dispose();
  }
}

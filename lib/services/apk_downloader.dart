import 'dart:async';
import 'dart:io';

import '../models/download_source.dart';
import '../models/release_info.dart';
import '../utils/sha256.dart';

/// 下载过程中的实时状态，供界面展示线路与速度
class DownloadProgress {
  const DownloadProgress({
    required this.source,
    required this.received,
    required this.total,
    required this.bytesPerSecond,
  });

  final DownloadSource source;
  final int received;
  final int total;
  final double bytesPerSecond;

  double get fraction => total <= 0 ? 0 : (received / total).clamp(0.0, 1.0);
}

/// 下载失败（所有线路都试过之后抛出）
class DownloadException implements Exception {
  const DownloadException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 探测与切换线路的阈值，测试里可以调小以缩短用例时间
class DownloadTuning {
  const DownloadTuning({
    this.probeSampleBytes = 256 * 1024,
    this.probeTimeout = const Duration(seconds: 6),
    this.minProbeBytes = 16 * 1024,
    this.speedWindow = const Duration(seconds: 3),
    this.slowGrace = const Duration(seconds: 5),
    this.minSpeedBytesPerSecond = 64 * 1024,
    this.maxAttempts = 5,
  });

  /// 探测时最多读取的字节数
  final int probeSampleBytes;

  /// 单条线路探测的整体超时
  final Duration probeTimeout;

  /// 探测至少读到的字节数，低于该值视为不可用
  final int minProbeBytes;

  /// 计算瞬时速度的滑动窗口
  final Duration speedWindow;

  /// 开始下载后先跑多久再判断速度（避免起步抖动误判）
  final Duration slowGrace;

  /// 低于该速度即切换线路
  final double minSpeedBytesPerSecond;

  /// 最多尝试的线路数
  final int maxAttempts;
}

/// 带断点续传与多源自动切换的 APK 下载器。
///
/// 流程：并行探测各线路速度 → 按速度排序依次尝试 → 下载中速度低于阈值时
/// 中断并换下一条线路，`.part` 文件保留，后续线路用 Range 接着下。
/// 全部线路都失败才抛异常；完整性校验（大小、SHA-256、APK 签名）与线路无关。
class ApkDownloader {
  ApkDownloader({
    HttpClient? client,
    required this.directory,
    List<DownloadSource>? sources,
    this.tuning = const DownloadTuning(),
  }) : _client = client ?? (HttpClient()..autoUncompress = false),
       sources = sources ?? DownloadSourceConfig.enabledDefaults;

  final HttpClient _client;
  final Directory directory;
  final List<DownloadSource> sources;
  final DownloadTuning tuning;

  Future<File> download(
    ReleaseAsset asset, {
    void Function(DownloadProgress progress)? onProgress,
  }) async {
    await directory.create(recursive: true);
    final target = File('${directory.path}/${asset.name}');
    final part = File('${target.path}.part');

    // 上次已下载完成且摘要一致，直接复用
    if (await target.exists() &&
        asset.size > 0 &&
        await target.length() == asset.size &&
        await _matchesDigest(target, asset)) {
      return target;
    }
    if (await target.exists()) {
      try {
        await target.delete();
      } catch (_) {
        // 删不掉就覆盖写入，不影响后续流程
      }
    }

    final enabled = sources.where((source) => source.enabled).toList();
    if (enabled.isEmpty) {
      throw const DownloadException('没有配置可用的下载线路');
    }

    final ranked = await _rank(asset, enabled);
    // 探测失败的线路排在最后兜底，万一探测误判还能继续下载
    final candidates = [
      ...ranked,
      ...enabled.where((source) => !ranked.contains(source)),
    ];
    final attempts = candidates
        .take(
          tuning.maxAttempts < candidates.length
              ? tuning.maxAttempts
              : candidates.length,
        )
        .toList();

    DownloadException? lastError;
    for (final source in attempts) {
      try {
        return await _downloadFrom(asset, source, part, target, onProgress);
      } on _SourceFailed catch (error) {
        lastError = DownloadException(error.message);
      } on SocketException catch (error) {
        lastError = DownloadException('网络连接失败（${error.message}）');
      } on TimeoutException {
        lastError = const DownloadException('下载超时，请稍后重试');
      } on HttpException catch (error) {
        lastError = DownloadException(error.message);
      } on FileSystemException catch (error) {
        lastError = DownloadException('写入安装包失败（${error.message}）');
      }
    }
    throw lastError ?? const DownloadException('下载失败，请检查网络后重试');
  }

  /// 并行探测各线路，返回可用线路并按速度从快到慢排序
  Future<List<DownloadSource>> _rank(
    ReleaseAsset asset,
    List<DownloadSource> sources,
  ) async {
    final origin = Uri.tryParse(asset.downloadUrl);
    if (origin == null) return const [];

    final probes = await Future.wait(
      sources.map((source) async {
        final speed = await _probe(asset, origin, source);
        return (source: source, speed: speed);
      }),
    );
    final healthy = probes.where((probe) => probe.speed != null).toList()
      ..sort((a, b) => b.speed!.compareTo(a.speed!));
    return [for (final probe in healthy) probe.source];
  }

  /// 读取一小段数据估算线路速度；返回 null 表示该线路不可用
  Future<double?> _probe(
    ReleaseAsset asset,
    Uri origin,
    DownloadSource source,
  ) async {
    final sample = tuning.probeSampleBytes;
    final expected = asset.size > 0 && asset.size < sample ? asset.size : sample;
    final required = expected < tuning.minProbeBytes
        ? expected
        : tuning.minProbeBytes;
    final watch = Stopwatch()..start();

    try {
      final request = await _client
          .getUrl(source.resolve(origin))
          .timeout(tuning.probeTimeout);
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'PomodoroClock')
        ..set(HttpHeaders.acceptEncodingHeader, 'identity')
        ..set(HttpHeaders.rangeHeader, 'bytes=0-${sample - 1}');

      final response = await request.close().timeout(tuning.probeTimeout);
      if (response.statusCode != HttpStatus.ok &&
          response.statusCode != HttpStatus.partialContent) {
        await response.drain<void>();
        return null;
      }

      var received = 0;
      final iterator = StreamIterator<List<int>>(response);
      try {
        while (received < expected) {
          if (!await iterator.moveNext().timeout(tuning.probeTimeout)) break;
          received += iterator.current.length;
          if (watch.elapsed >= tuning.probeTimeout) break;
        }
      } finally {
        await iterator.cancel();
      }

      if (received < required) return null;
      final micros = watch.elapsedMicroseconds;
      if (micros <= 0) return null;
      return received * 1000000 / micros;
    } catch (_) {
      return null;
    }
  }

  /// 从单条线路下载；失败或过慢时抛出 [_SourceFailed] 交给上层换线
  Future<File> _downloadFrom(
    ReleaseAsset asset,
    DownloadSource source,
    File part,
    File target,
    void Function(DownloadProgress progress)? onProgress,
  ) async {
    final uri = source.resolve(Uri.parse(asset.downloadUrl));

    var start = await part.exists() ? await part.length() : 0;
    // 本地残留比远端还大，说明是别的版本或已损坏，直接重来
    if (asset.size > 0 && start > asset.size) {
      await part.delete();
      start = 0;
    }
    if (asset.size > 0 && start == asset.size) {
      if (!await _matchesDigest(part, asset)) {
        await part.delete();
        throw const _SourceFailed('安装包摘要校验失败，已丢弃并重新下载');
      }
      return part.rename(target.path);
    }

    final request = await _client.getUrl(uri);
    request.headers
      ..set(HttpHeaders.userAgentHeader, 'PomodoroClock')
      // 关闭压缩，保证 Range 偏移与远端字节一致
      ..set(HttpHeaders.acceptEncodingHeader, 'identity');
    if (start > 0) {
      request.headers.set(HttpHeaders.rangeHeader, 'bytes=$start-');
    }

    final response = await request.close();
    final resumed = response.statusCode == HttpStatus.partialContent;
    // 换线后服务端不认 Range 时从头写，避免不同线路的字节拼成损坏文件
    if (!resumed && start > 0) {
      start = 0;
      await part.writeAsBytes(const []);
    }
    if (response.statusCode != HttpStatus.ok && !resumed) {
      await response.drain<void>();
      throw _SourceFailed('${source.name} 返回 ${response.statusCode}');
    }

    var received = start;
    var aborted = false;
    final meter = _SpeedMeter(tuning.speedWindow);
    final watch = Stopwatch()..start();
    final sink = part.openWrite(mode: FileMode.append);

    try {
      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        meter.add(chunk.length, watch.elapsed);
        onProgress?.call(
          DownloadProgress(
            source: source,
            received: received,
            total: asset.size,
            bytesPerSecond: meter.speed,
          ),
        );
        // 过了起步宽限期仍明显低于阈值，就放弃这条线路
        if (watch.elapsed >= tuning.slowGrace &&
            meter.speed < tuning.minSpeedBytesPerSecond) {
          aborted = true;
          break;
        }
      }
    } finally {
      await sink.flush();
      await sink.close();
    }

    if (aborted) {
      throw _SourceFailed('${source.name} 速度过慢，已切换线路');
    }

    final length = await part.length();
    if (asset.size > 0 && length != asset.size) {
      throw const _SourceFailed('安装包大小不一致，可能下载不完整');
    }
    if (!await _matchesDigest(part, asset)) {
      await part.delete();
      throw const _SourceFailed('安装包摘要校验失败，已丢弃并重新下载');
    }
    return part.rename(target.path);
  }

  /// GitHub 返回的 digest 形如 `sha256:...`；没有该字段时跳过摘要校验
  Future<bool> _matchesDigest(File file, ReleaseAsset asset) async {
    final digest = asset.digest?.toLowerCase().trim();
    if (digest == null || digest.isEmpty) return true;
    if (!digest.startsWith('sha256:')) return true;
    final expected = digest.substring('sha256:'.length);
    final actual = await sha256HexOfFile(file);
    return actual == expected;
  }

  void dispose() => _client.close(force: true);
}

/// 单条线路的内部失败信号
class _SourceFailed implements Exception {
  const _SourceFailed(this.message);

  final String message;
}

/// 滑动窗口速度计，避免单个慢数据包把整体速度拉低
class _SpeedMeter {
  _SpeedMeter(this.window);

  final Duration window;
  final List<(int micros, int bytes)> _samples = [];
  int _bytes = 0;

  void add(int length, Duration elapsed) {
    final micros = elapsed.inMicroseconds;
    _samples.add((micros, length));
    _bytes += length;
    while (_samples.length > 1 &&
        micros - _samples.first.$1 > window.inMicroseconds) {
      _bytes -= _samples.removeAt(0).$2;
    }
  }

  double get speed {
    if (_samples.isEmpty) return 0;
    final span = _samples.last.$1 - _samples.first.$1;
    final micros = span > 0 ? span : _samples.last.$1;
    if (micros <= 0) return 0;
    return _bytes * 1000000 / micros;
  }
}

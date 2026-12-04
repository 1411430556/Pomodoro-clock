import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pomodoro/models/release_info.dart';
import 'package:pomodoro/services/storage_service.dart';
import 'package:pomodoro/services/update_service.dart';
import 'package:pomodoro/state/update_controller.dart';

class _FakeUpdateService extends UpdateService {
  _FakeUpdateService(this._results);

  final List<LatestReleaseResult> _results;
  final List<String?> etags = [];
  int calls = 0;

  @override
  Future<LatestReleaseResult> fetchLatest({String? etag}) async {
    etags.add(etag);
    final index = calls < _results.length ? calls : _results.length - 1;
    calls++;
    return _results[index];
  }
}

ReleaseInfo _release(String version) => ReleaseInfo(
  version: version,
  tag: 'v$version',
  body: '更新内容',
  publishedAt: DateTime(2026, 12, 4),
  assets: [
    ReleaseAsset(
      name: 'pomodoro-$version.apk',
      size: 1024,
      downloadUrl: 'https://example.com/pomodoro-$version.apk',
    ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await StorageService.instance.clear();
    PackageInfo.setMockInitialValues(
      appName: '番茄钟',
      packageName: 'com.tomato.pomodoro',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  test('首次无更新后再次手动检查会重新请求并拿到新版本', () async {
    final service = _FakeUpdateService([
      LatestReleaseResult(release: _release('1.0.0'), etag: 'W/"a"'),
      LatestReleaseResult(release: _release('1.1.0'), etag: 'W/"b"'),
    ]);
    final controller = UpdateController(
      service: service,
      storage: StorageService.instance,
    );
    addTearDown(controller.dispose);

    await controller.check();
    expect(controller.phase, UpdatePhase.upToDate);

    await controller.check();
    expect(controller.phase, UpdatePhase.available);
    expect(controller.release?.version, '1.1.0');
    expect(service.calls, 2);
  });

  test('手动检查不带 ETag，静默检查才复用缓存', () async {
    final service = _FakeUpdateService([
      LatestReleaseResult(release: _release('1.1.0'), etag: 'W/"a"'),
      const LatestReleaseResult(notModified: true, etag: 'W/"a"'),
      LatestReleaseResult(release: _release('1.1.0'), etag: 'W/"a"'),
    ]);
    final controller = UpdateController(
      service: service,
      storage: StorageService.instance,
    );
    addTearDown(controller.dispose);

    await controller.check(silent: true);
    await controller.check(silent: true);
    await controller.check();

    expect(service.etags, [null, 'W/"a"', null]);
  });

  test('连点两次检查只发出一次请求', () async {
    final service = _FakeUpdateService([
      LatestReleaseResult(release: _release('1.0.0'), etag: 'W/"a"'),
    ]);
    final controller = UpdateController(
      service: service,
      storage: StorageService.instance,
    );
    addTearDown(controller.dispose);

    await Future.wait([controller.check(), controller.check()]);
    expect(service.calls, 1);
  });

  test('检测到无更新时清除未读红点', () async {
    final service = _FakeUpdateService([
      LatestReleaseResult(release: _release('1.1.0'), etag: 'W/"a"'),
      LatestReleaseResult(release: _release('1.0.0'), etag: 'W/"b"'),
    ]);
    final controller = UpdateController(
      service: service,
      storage: StorageService.instance,
    );
    addTearDown(controller.dispose);

    await controller.check();
    expect(controller.phase, UpdatePhase.available);
    expect(controller.hasUnseenUpdate, isTrue);

    await controller.check();
    expect(controller.phase, UpdatePhase.upToDate);
    expect(controller.hasUnseenUpdate, isFalse);
  });
}

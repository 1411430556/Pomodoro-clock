import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pomodoro/models/release_info.dart';
import 'package:pomodoro/services/update_service.dart';

Map<String, dynamic> _releaseJson({bool withApk = true}) => {
  'tag_name': 'v1.5.0',
  'body': '### 新增\n\n- 检查更新',
  'published_at': '2026-12-04T10:00:00Z',
  'assets': [
    if (withApk)
      {
        'name': 'pomodoro-1.5.0.apk',
        'size': 1234,
        'browser_download_url': 'https://example.com/pomodoro-1.5.0.apk',
      },
  ],
};

void main() {
  group('ReleaseInfo', () {
    test('解析版本、正文与资产', () {
      final release = ReleaseInfo.fromJson(_releaseJson());
      expect(release, isNotNull);
      expect(release!.version, '1.5.0');
      expect(release.body, contains('检查更新'));
      expect(release.publishedAt, isNotNull);
    });

    test('优先匹配 pomodoro-<version>.apk', () {
      final release = ReleaseInfo.fromJson({
        'tag_name': 'v1.5.0',
        'assets': [
          {
            'name': 'other.apk',
            'size': 1,
            'browser_download_url': 'https://example.com/other.apk',
          },
          {
            'name': 'pomodoro-1.5.0.apk',
            'size': 2,
            'browser_download_url': 'https://example.com/pomodoro-1.5.0.apk',
          },
        ],
      })!;
      expect(release.pickApk()?.name, 'pomodoro-1.5.0.apk');
    });

    test('toJson 后仍能还原（用于本地缓存）', () {
      final release = ReleaseInfo.fromJson(_releaseJson())!;
      final restored = ReleaseInfo.fromJson(release.toJson())!;
      expect(restored.version, release.version);
      expect(
        restored.assets.single.downloadUrl,
        release.assets.single.downloadUrl,
      );
      expect(restored.publishedAt, release.publishedAt);
    });
  });

  group('UpdateService', () {
    late HttpServer server;
    late UpdateService service;

    Future<UpdateService> start(
      Future<void> Function(HttpRequest request) handler,
    ) async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen(handler);
      service = UpdateService(
        client: HttpClient(),
        apiBase: 'http://127.0.0.1:${server.port}',
        repo: 'demo/pomodoro',
      );
      return service;
    }

    tearDown(() async {
      service.dispose();
      await server.close(force: true);
    });

    test('200 返回解析后的版本与 ETag', () async {
      await start((request) async {
        request.response.headers.set(HttpHeaders.etagHeader, 'W/"abc"');
        request.response.write(jsonEncode(_releaseJson()));
        await request.response.close();
      });

      final result = await service.fetchLatest();
      expect(result.release?.version, '1.5.0');
      expect(result.etag, 'W/"abc"');
      expect(result.notModified, isFalse);
    });

    test('304 标记为未变更', () async {
      await start((request) async {
        request.response.statusCode = HttpStatus.notModified;
        await request.response.close();
      });

      final result = await service.fetchLatest(etag: 'W/"abc"');
      expect(result.notModified, isTrue);
      expect(result.release, isNull);
    });

    test('403 + 配额耗尽抛出 rateLimited 并带上重置时间', () async {
      final reset = DateTime.now().add(const Duration(minutes: 30));
      await start((request) async {
        request.response.statusCode = HttpStatus.forbidden;
        request.response.headers.set('x-ratelimit-remaining', '0');
        request.response.headers.set(
          'x-ratelimit-reset',
          '${reset.millisecondsSinceEpoch ~/ 1000}',
        );
        await request.response.close();
      });

      await expectLater(
        service.fetchLatest(),
        throwsA(
          isA<UpdateException>()
              .having((e) => e.kind, 'kind', UpdateErrorKind.rateLimited)
              .having((e) => e.retryAt, 'retryAt', isNotNull),
        ),
      );
    });

    test('404 抛出 notFound', () async {
      await start((request) async {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      });

      await expectLater(
        service.fetchLatest(),
        throwsA(
          isA<UpdateException>().having(
            (e) => e.kind,
            'kind',
            UpdateErrorKind.notFound,
          ),
        ),
      );
    });

    test('没有 apk 资产时抛出 noAsset', () async {
      await start((request) async {
        request.response.write(jsonEncode(_releaseJson(withApk: false)));
        await request.response.close();
      });

      await expectLater(
        service.fetchLatest(),
        throwsA(
          isA<UpdateException>().having(
            (e) => e.kind,
            'kind',
            UpdateErrorKind.noAsset,
          ),
        ),
      );
    });
  });
}

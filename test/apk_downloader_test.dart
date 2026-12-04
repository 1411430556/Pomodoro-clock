import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pomodoro/models/release_info.dart';
import 'package:pomodoro/services/apk_downloader.dart';
import 'package:pomodoro/services/download_source.dart';
import 'package:pomodoro/utils/sha256.dart';

const _local = DownloadSource(
  id: 'local',
  name: '本地线路',
  kind: DownloadSourceKind.direct,
);

void main() {
  group('ApkDownloader', () {
    final payload = List<int>.generate(1000, (index) => index % 256);
    final servers = <HttpServer>[];
    late Directory directory;
    ApkDownloader? downloader;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('pomodoro_update_test');
    });

    tearDown(() async {
      downloader?.dispose();
      for (final server in servers) {
        await server.close(force: true);
      }
      servers.clear();
      if (await directory.exists()) await directory.delete(recursive: true);
    });

    ReleaseAsset assetFor(Uri uri, {String? digest}) => ReleaseAsset(
      name: 'pomodoro-1.5.1.apk',
      size: payload.length,
      downloadUrl: uri.toString(),
      digest: digest,
    );

    Future<HttpServer> serve(
      Future<void> Function(HttpRequest request) handler,
    ) async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      servers.add(server);
      server.listen(handler);
      return server;
    }

    Uri urlOf(HttpServer server) =>
        Uri.parse('http://127.0.0.1:${server.port}/apk');

    DownloadSource proxyTo(HttpServer server, String id, String name) =>
        DownloadSource(
          id: id,
          name: name,
          prefix: 'http://127.0.0.1:${server.port}/',
        );

    ApkDownloader create(
      List<DownloadSource> sources, {
      DownloadTuning tuning = const DownloadTuning(),
    }) {
      downloader = ApkDownloader(
        client: HttpClient(),
        directory: directory,
        sources: sources,
        tuning: tuning,
      );
      return downloader!;
    }

    int rangeStart(HttpRequest request) {
      final range = request.headers.value(HttpHeaders.rangeHeader);
      if (range == null) return 0;
      return int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)!.group(1)!);
    }

    Future<void> servePayload(HttpRequest request) async {
      final start = rangeStart(request);
      if (start >= payload.length) {
        request.response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        await request.response.close();
        return;
      }
      if (start > 0) {
        request.response.statusCode = HttpStatus.partialContent;
        request.response.headers.set(
          'content-range',
          'bytes $start-${payload.length - 1}/${payload.length}',
        );
      }
      request.response.add(payload.sublist(start));
      await request.response.close();
    }

    test('完整下载并回报进度', () async {
      final server = await serve(servePayload);

      final progress = <DownloadProgress>[];
      final file = await create(const [_local]).download(
        assetFor(urlOf(server)),
        onProgress: progress.add,
      );

      expect(await file.length(), payload.length);
      expect(progress.last.fraction, closeTo(1.0, 0.001));
      expect(progress.last.source.id, 'local');
    });

    test('存在 .part 时用 Range 续传', () async {
      final ranges = <String>[];
      final server = await serve((request) async {
        ranges.add(request.headers.value(HttpHeaders.rangeHeader) ?? '');
        await servePayload(request);
      });

      final asset = assetFor(urlOf(server));
      await File(
        '${directory.path}/${asset.name}.part',
      ).writeAsBytes(payload.sublist(0, 300));

      final file = await create(const [_local]).download(asset);
      expect(ranges.last, 'bytes=300-');
      expect(await file.readAsBytes(), payload);
    });

    test('服务端忽略 Range 时从头重写', () async {
      final server = await serve((request) async {
        request.response.add(payload);
        await request.response.close();
      });

      final asset = assetFor(urlOf(server));
      await File(
        '${directory.path}/${asset.name}.part',
      ).writeAsBytes(payload.sublist(0, 300));

      final file = await create(const [_local]).download(asset);
      expect(await file.readAsBytes(), payload);
    });

    test('摘要一致时完成下载', () async {
      final server = await serve(servePayload);

      final file = await create(const [_local]).download(
        assetFor(urlOf(server), digest: 'sha256:${sha256Hex(payload)}'),
      );
      expect(await file.readAsBytes(), payload);
    });

    test('摘要不一致时丢弃文件并报错', () async {
      final server = await serve(servePayload);
      final asset = assetFor(urlOf(server), digest: 'sha256:${'0' * 64}');

      await expectLater(
        create(const [_local]).download(asset),
        throwsA(
          isA<DownloadException>().having(
            (error) => error.message,
            'message',
            contains('摘要'),
          ),
        ),
      );
      expect(await File('${directory.path}/${asset.name}').exists(), isFalse);
      expect(
        await File('${directory.path}/${asset.name}.part').exists(),
        isFalse,
      );
    });

    test('首选线路不可用时自动回退到可用线路', () async {
      final server = await serve(servePayload);
      const dead = DownloadSource(
        id: 'dead',
        name: '不可用线路',
        prefix: 'http://127.0.0.1:1/',
      );

      final progress = <DownloadProgress>[];
      final file = await create(
        const [dead, _local],
        tuning: const DownloadTuning(probeTimeout: Duration(seconds: 1)),
      ).download(assetFor(urlOf(server)), onProgress: progress.add);

      expect(await file.readAsBytes(), payload);
      expect(progress.map((item) => item.source.id).toSet(), {'local'});
    });

    test('速度低于阈值时切换到更快的线路并续传', () async {
      var slowCalls = 0;
      final slowServer = await serve((request) async {
        slowCalls++;
        // 探测阶段正常响应，让慢线路在排序里靠前
        if (slowCalls == 1) {
          await servePayload(request);
          return;
        }
        try {
          // 只发开头一段，客户端应该很快判定过慢并切走
          for (var i = 0; i < payload.length && i < 200; i += 10) {
            request.response.add(
              payload.sublist(i, min(i + 10, payload.length)),
            );
            await request.response.flush();
            await Future<void>.delayed(const Duration(milliseconds: 30));
          }
          await request.response.close();
        } catch (_) {
          // 客户端切走后连接被关闭，忽略写入异常
        }
      });

      var fastCalls = 0;
      var fastRange = '';
      final fastServer = await serve((request) async {
        fastCalls++;
        if (fastCalls == 1) {
          // 探测阶段故意慢一点，确保慢线路排在第一
          await Future<void>.delayed(const Duration(milliseconds: 200));
          await servePayload(request);
          return;
        }
        fastRange = request.headers.value(HttpHeaders.rangeHeader) ?? '';
        await servePayload(request);
      });

      final progress = <DownloadProgress>[];
      final file = await create(
        [
          proxyTo(slowServer, 'slow', '慢线路'),
          proxyTo(fastServer, 'fast', '快线路'),
        ],
        tuning: const DownloadTuning(
          probeTimeout: Duration(seconds: 2),
          speedWindow: Duration(milliseconds: 200),
          slowGrace: Duration(milliseconds: 50),
          minSpeedBytesPerSecond: 100 * 1024,
          maxAttempts: 2,
        ),
      ).download(assetFor(urlOf(fastServer)), onProgress: progress.add);

      expect(await file.readAsBytes(), payload);
      expect(
        progress.map((item) => item.source.id).toSet(),
        containsAll(['slow', 'fast']),
      );
      final start = int.parse(
        RegExp(r'bytes=(\d+)').firstMatch(fastRange)!.group(1)!,
      );
      expect(start, greaterThan(0));
    });

    test('所有线路都不可用时抛出可读错误', () async {
      const deadA = DownloadSource(
        id: 'a',
        name: '线路 A',
        prefix: 'http://127.0.0.1:1/',
      );
      const deadB = DownloadSource(
        id: 'b',
        name: '线路 B',
        prefix: 'http://127.0.0.1:2/',
      );

      await expectLater(
        create(
          const [deadA, deadB],
          tuning: const DownloadTuning(
            probeTimeout: Duration(milliseconds: 800),
          ),
        ).download(
          assetFor(
            Uri.parse('https://github.com/1/Pomodoro-clock/releases/x.apk'),
          ),
        ),
        throwsA(isA<DownloadException>()),
      );
    });
  });
}

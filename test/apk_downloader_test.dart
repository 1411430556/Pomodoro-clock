import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pomodoro/models/release_info.dart';
import 'package:pomodoro/services/apk_downloader.dart';

void main() {
  group('ApkDownloader', () {
    late HttpServer server;
    late Directory directory;
    late ApkDownloader downloader;

    final payload = List<int>.generate(1000, (index) => index % 256);

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('pomodoro_update_test');
    });

    tearDown(() async {
      downloader.dispose();
      await server.close(force: true);
      if (await directory.exists()) await directory.delete(recursive: true);
    });

    ReleaseAsset assetFor(Uri uri) => ReleaseAsset(
      name: 'pomodoro-1.5.0.apk',
      size: payload.length,
      downloadUrl: uri.toString(),
    );

    Future<ApkDownloader> start(
      Future<void> Function(HttpRequest request) handler,
    ) async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen(handler);
      downloader = ApkDownloader(client: HttpClient(), directory: directory);
      return downloader;
    }

    test('完整下载并回报进度', () async {
      await start((request) async {
        request.response.add(payload);
        await request.response.close();
      });

      final progress = <double>[];
      final file = await downloader.download(
        assetFor(Uri.parse('http://127.0.0.1:${server.port}/apk')),
        onProgress: progress.add,
      );

      expect(await file.length(), payload.length);
      expect(progress.last, closeTo(1.0, 0.001));
    });

    test('存在 .part 时用 Range 续传', () async {
      var sawRange = '';
      await start((request) async {
        sawRange = request.headers.value(HttpHeaders.rangeHeader) ?? '';
        final startAt =
            int.tryParse(
              sawRange.replaceFirst('bytes=', '').replaceFirst('-', ''),
            ) ??
            0;
        request.response.statusCode = HttpStatus.partialContent;
        request.response.headers.set(
          'content-range',
          'bytes $startAt-${payload.length - 1}/${payload.length}',
        );
        request.response.add(payload.sublist(startAt));
        await request.response.close();
      });

      final asset = assetFor(Uri.parse('http://127.0.0.1:${server.port}/apk'));
      await File('${directory.path}/${asset.name}.part')
          .writeAsBytes(payload.sublist(0, 300));

      final file = await downloader.download(asset);
      expect(sawRange, 'bytes=300-');
      expect(await file.length(), payload.length);
      expect(await file.readAsBytes(), payload);
    });

    test('服务端忽略 Range 时从头重写', () async {
      await start((request) async {
        request.response.add(payload);
        await request.response.close();
      });

      final asset = assetFor(Uri.parse('http://127.0.0.1:${server.port}/apk'));
      await File('${directory.path}/${asset.name}.part')
          .writeAsBytes(payload.sublist(0, 300));

      final file = await downloader.download(asset);
      expect(await file.readAsBytes(), payload);
    });
  });
}

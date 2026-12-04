import 'dart:io';

import '../models/release_info.dart';

/// 带断点续传的 APK 下载器。
///
/// 失败时保留 `.part` 文件，下次从已下载的字节数继续。
class ApkDownloader {
  ApkDownloader({HttpClient? client, required this.directory})
    : _client = client ?? (HttpClient()..autoUncompress = false);

  final HttpClient _client;
  final Directory directory;

  Future<File> download(
    ReleaseAsset asset, {
    void Function(double progress)? onProgress,
  }) async {
    await directory.create(recursive: true);
    final target = File('${directory.path}/${asset.name}');
    final part = File('${target.path}.part');

    var start = await part.exists() ? await part.length() : 0;
    // 本地残留比远端还大，说明是别的版本或已损坏，直接重来
    if (start > asset.size) {
      await part.delete();
      start = 0;
    }
    if (asset.size > 0 && start == asset.size) {
      await part.rename(target.path);
      return target;
    }

    // 每次续传都重新请求 browser_download_url，拿到新的 302 签名地址
    final request = await _client.getUrl(Uri.parse(asset.downloadUrl));
    request.headers
      ..set(HttpHeaders.userAgentHeader, 'PomodoroClock')
      // 关闭压缩，保证 Range 偏移与远端字节一致
      ..set(HttpHeaders.acceptEncodingHeader, 'identity');
    if (start > 0) {
      request.headers.set(HttpHeaders.rangeHeader, 'bytes=$start-');
    }

    final response = await request.close();
    final resumed = response.statusCode == HttpStatus.partialContent;
    // 服务端不认 Range 时从头写，避免拼出损坏文件
    if (!resumed && start > 0) {
      start = 0;
      await part.writeAsBytes(const []);
    }
    if (response.statusCode != HttpStatus.ok && !resumed) {
      await response.drain<void>();
      throw HttpException(
        '下载失败（${response.statusCode}）',
        uri: Uri.parse(asset.downloadUrl),
      );
    }

    var received = start;
    final sink = part.openWrite(mode: FileMode.append);
    try {
      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        if (asset.size > 0) {
          onProgress?.call((received / asset.size).clamp(0.0, 1.0));
        }
      }
    } finally {
      await sink.flush();
      await sink.close();
    }

    final length = await part.length();
    if (asset.size > 0 && length != asset.size) {
      throw const HttpException('安装包大小不一致，可能下载不完整');
    }
    return part.rename(target.path);
  }

  void dispose() => _client.close(force: true);
}

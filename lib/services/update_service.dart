import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/release_info.dart';

enum UpdateErrorKind {
  network,
  timeout,
  rateLimited,
  notFound,
  server,
  badPayload,
  noAsset,
}

class UpdateException implements Exception {
  const UpdateException(this.kind, this.message, {this.retryAt});

  final UpdateErrorKind kind;
  final String message;
  final DateTime? retryAt;

  @override
  String toString() => message;
}

class LatestReleaseResult {
  const LatestReleaseResult({
    this.release,
    this.etag,
    this.notModified = false,
  });

  final ReleaseInfo? release;
  final String? etag;
  final bool notModified;
}

/// 调用 GitHub Releases API。
///
/// 公开仓库不鉴权，匿名配额 60 次/小时/IP；配合 ETag 条件请求，
/// 304 不消耗配额，正常使用远低于上限。
class UpdateService {
  UpdateService({HttpClient? client, String? apiBase, String? repo})
    : _client =
          client ??
          (HttpClient()..connectionTimeout = const Duration(seconds: 15)),
      _apiBase = apiBase ?? 'https://api.github.com',
      _repo = repo ?? '1411430556/Pomodoro-clock';

  final HttpClient _client;
  final String _apiBase;
  final String _repo;

  Future<LatestReleaseResult> fetchLatest({String? etag}) async {
    final uri = Uri.parse('$_apiBase/repos/$_repo/releases/latest');
    final HttpClientResponse response;
    try {
      final request = await _client
          .getUrl(uri)
          .timeout(const Duration(seconds: 15));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set('X-GitHub-Api-Version', '2022-11-28')
        // GitHub 要求必须带 User-Agent，否则直接 403
        ..set(HttpHeaders.userAgentHeader, 'PomodoroClock')
        ..set(HttpHeaders.acceptEncodingHeader, 'identity');
      if (etag != null && etag.isNotEmpty) {
        request.headers.set(HttpHeaders.ifNoneMatchHeader, etag);
      }
      response = await request.close().timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const UpdateException(
        UpdateErrorKind.timeout,
        '连接 GitHub 超时，请检查网络',
      );
    } on SocketException {
      throw const UpdateException(UpdateErrorKind.network, '网络不可用，请检查网络或代理');
    } on HandshakeException {
      throw const UpdateException(UpdateErrorKind.network, '网络连接异常，请稍后重试');
    }

    if (response.statusCode == HttpStatus.notModified) {
      await response.drain<void>();
      return LatestReleaseResult(etag: etag, notModified: true);
    }
    if (response.statusCode == HttpStatus.notFound) {
      await response.drain<void>();
      throw const UpdateException(UpdateErrorKind.notFound, '暂无发布版本');
    }
    if (response.statusCode == HttpStatus.forbidden ||
        response.statusCode == HttpStatus.tooManyRequests) {
      final remaining = response.headers.value('x-ratelimit-remaining');
      final reset = response.headers.value('x-ratelimit-reset');
      final retryAfter = int.tryParse(
        response.headers.value('retry-after') ?? '',
      );
      await response.drain<void>();
      if (response.statusCode == HttpStatus.tooManyRequests &&
          retryAfter != null) {
        throw UpdateException(
          UpdateErrorKind.rateLimited,
          '请求过于频繁，请稍后重试',
          retryAt: DateTime.now().add(Duration(seconds: retryAfter)),
        );
      }
      if (remaining == '0' && reset != null) {
        final seconds = int.tryParse(reset) ?? 0;
        throw UpdateException(
          UpdateErrorKind.rateLimited,
          '检查次数已用完，请稍后再试',
          retryAt: DateTime.fromMillisecondsSinceEpoch(seconds * 1000),
        );
      }
      throw const UpdateException(
        UpdateErrorKind.network,
        'GitHub 拒绝了请求，请检查网络环境',
      );
    }
    if (response.statusCode >= 500) {
      await response.drain<void>();
      throw const UpdateException(UpdateErrorKind.server, 'GitHub 服务暂时不可用');
    }
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw UpdateException(
        UpdateErrorKind.server,
        '请求失败（${response.statusCode}）',
      );
    }

    final body = await response.transform(utf8.decoder).join();
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw const UpdateException(UpdateErrorKind.badPayload, '版本信息解析失败');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const UpdateException(UpdateErrorKind.badPayload, '版本信息格式异常');
    }
    final release = ReleaseInfo.fromJson(decoded);
    if (release == null || release.pickApk() == null) {
      throw const UpdateException(UpdateErrorKind.noAsset, '该版本未提供安装包');
    }
    return LatestReleaseResult(
      release: release,
      etag: response.headers.value(HttpHeaders.etagHeader),
    );
  }

  void dispose() => _client.close(force: true);
}

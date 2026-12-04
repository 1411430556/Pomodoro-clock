/// GitHub Release 里的安装包资产
class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.size,
    required this.downloadUrl,
    this.digest,
  });

  final String name;

  /// 字节数，用于下载进度与完整性校验
  final int size;

  /// browser_download_url，会 302 到有时效的 CDN 地址
  final String downloadUrl;

  /// 较新的 API 会返回 sha256:...，没有则为 null
  final String? digest;

  static ReleaseAsset? fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String?;
    final url =
        (json['browser_download_url'] ?? json['downloadUrl']) as String?;
    if (name == null || url == null) return null;
    return ReleaseAsset(
      name: name,
      size: (json['size'] as num?)?.toInt() ?? 0,
      downloadUrl: url,
      digest: json['digest'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'size': size,
    'browser_download_url': downloadUrl,
    if (digest != null) 'digest': digest,
  };
}

/// 一个发布版本
class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.tag,
    required this.body,
    required this.publishedAt,
    required this.assets,
  });

  /// 去掉前导 v 的版本号，如 1.5.0
  final String version;

  /// 原始 tag，如 v1.5.0
  final String tag;
  final String body;
  final DateTime? publishedAt;
  final List<ReleaseAsset> assets;

  static ReleaseInfo? fromJson(Map<String, dynamic> json) {
    final tag = json['tag_name'] as String?;
    if (tag == null) return null;
    final version =
        (json['version'] as String?) ?? tag.replaceFirst(RegExp('^[vV]'), '');
    final rawAssets = (json['assets'] as List?) ?? const [];
    final assets = rawAssets
        .whereType<Map>()
        .map((item) => ReleaseAsset.fromJson(item.cast<String, dynamic>()))
        .whereType<ReleaseAsset>()
        .toList();
    final publishedAt =
        (json['published_at'] ?? json['publishedAt']) as String?;
    return ReleaseInfo(
      version: version,
      tag: tag,
      body: (json['body'] as String?) ?? '',
      publishedAt: publishedAt == null ? null : DateTime.tryParse(publishedAt),
      assets: assets,
    );
  }

  Map<String, dynamic> toJson() => {
    'tag_name': tag,
    'version': version,
    'body': body,
    'published_at': publishedAt?.toIso8601String(),
    'assets': [for (final asset in assets) asset.toJson()],
  };

  /// 优先精确匹配 `pomodoro-<version>.apk`，否则回退到第一个 apk
  ReleaseAsset? pickApk() {
    final apks = assets
        .where((asset) => asset.name.toLowerCase().endsWith('.apk'))
        .toList();
    if (apks.isEmpty) return null;
    final expected = 'pomodoro-$version.apk';
    return apks.firstWhere(
      (asset) => asset.name == expected,
      orElse: () => apks.first,
    );
  }
}

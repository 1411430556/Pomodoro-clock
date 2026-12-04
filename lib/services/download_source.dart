/// 下载线路的类型
enum DownloadSourceKind {
  /// GitHub 官方直连（release 地址会 302 到官方 CDN）
  direct,

  /// 前缀式加速代理：在原始下载地址前拼接代理前缀
  proxy,
}

/// 一条 APK 下载线路。
///
/// 前缀式代理的用法与常见 GitHub 加速站一致：
/// `https://ghfast.top/https://github.com/{owner}/{repo}/releases/download/...`
class DownloadSource {
  const DownloadSource({
    required this.id,
    required this.name,
    this.kind = DownloadSourceKind.proxy,
    this.prefix = '',
    this.enabled = true,
  });

  /// 稳定标识，用于日志与去重
  final String id;

  /// 展示给用户的线路名称，会出现在下载进度里
  final String name;

  final DownloadSourceKind kind;

  /// 代理前缀，需以 `/` 结尾；直连线路留空
  final String prefix;

  /// 关闭后探测与下载都会跳过该线路
  final bool enabled;

  /// 把 GitHub 原始下载地址映射成该线路的实际地址
  Uri resolve(Uri origin) {
    if (kind == DownloadSourceKind.direct) return origin;
    final normalized = prefix.endsWith('/') ? prefix : '$prefix/';
    return Uri.parse('$normalized$origin');
  }
}

/// 内置下载线路配置。
///
/// 要新增加速节点：在 [defaults] 里追加一条 [DownloadSource] 即可，
/// 探测、排序、失败切换都会自动生效；临时停用某个节点把 enabled 设为 false。
class DownloadSourceConfig {
  const DownloadSourceConfig._();

  static const List<DownloadSource> defaults = [
    DownloadSource(
      id: 'github',
      name: 'GitHub 官方',
      kind: DownloadSourceKind.direct,
    ),
    DownloadSource(id: 'ghfast', name: 'ghfast 加速', prefix: 'https://ghfast.top/'),
    DownloadSource(
      id: 'gh-proxy',
      name: 'GH-Proxy 加速',
      prefix: 'https://gh-proxy.com/',
    ),
    DownloadSource(
      id: 'ghproxy-net',
      name: 'ghproxy.net 加速',
      prefix: 'https://ghproxy.net/',
    ),
    DownloadSource(
      id: 'moeyy',
      name: 'Moeyy 加速',
      prefix: 'https://github.moeyy.xyz/',
    ),
  ];

  /// 默认配置中启用的线路
  static List<DownloadSource> get enabledDefaults =>
      defaults.where((source) => source.enabled).toList();
}

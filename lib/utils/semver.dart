/// 语义化版本，只实现优先级比较所需的规则（忽略 build 元数据）
class SemVersion implements Comparable<SemVersion> {
  const SemVersion(
    this.major,
    this.minor,
    this.patch, [
    this.preRelease = const [],
  ]);

  final int major;
  final int minor;
  final int patch;
  final List<String> preRelease;

  static final RegExp _pattern = RegExp(
    r'^[vV]?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$',
  );

  /// 解析失败返回 null，由调用方决定提示文案，不抛异常
  static SemVersion? tryParse(String raw) {
    final match = _pattern.firstMatch(raw.trim());
    if (match == null) return null;
    final pre = match[4];
    return SemVersion(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
      pre == null ? const [] : pre.split('.'),
    );
  }

  bool get isPreRelease => preRelease.isNotEmpty;

  @override
  int compareTo(SemVersion other) {
    var result = major.compareTo(other.major);
    if (result != 0) return result;
    result = minor.compareTo(other.minor);
    if (result != 0) return result;
    result = patch.compareTo(other.patch);
    if (result != 0) return result;

    // 同核心版本时，正式版优先级高于预发布
    if (preRelease.isEmpty && other.preRelease.isEmpty) return 0;
    if (preRelease.isEmpty) return 1;
    if (other.preRelease.isEmpty) return -1;

    final length = preRelease.length < other.preRelease.length
        ? preRelease.length
        : other.preRelease.length;
    for (var i = 0; i < length; i++) {
      result = _compareIdentifier(preRelease[i], other.preRelease[i]);
      if (result != 0) return result;
    }
    return preRelease.length.compareTo(other.preRelease.length);
  }

  /// 数字标识按数值比较且低于字母标识；字母按字典序
  static int _compareIdentifier(String a, String b) {
    final aNum = int.tryParse(a);
    final bNum = int.tryParse(b);
    if (aNum != null && bNum != null) return aNum.compareTo(bNum);
    if (aNum != null) return -1;
    if (bNum != null) return 1;
    return a.compareTo(b);
  }

  bool operator >(SemVersion other) => compareTo(other) > 0;

  bool operator <(SemVersion other) => compareTo(other) < 0;

  @override
  String toString() => preRelease.isEmpty
      ? '$major.$minor.$patch'
      : '$major.$minor.$patch-${preRelease.join('.')}';
}

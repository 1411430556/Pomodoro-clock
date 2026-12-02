import 'dart:convert';

/// 轻量的本地持久化封装。
///
/// 首轮交付目标是「零第三方插件」，因此这里先用内存实现，
/// 关掉 App 数据即重置。后续接 shared_preferences 时只需替换这一层的读写。
class StorageService {
  StorageService._();

  static final StorageService instance = StorageService._();

  final Map<String, String> _memory = {};

  /// 是否已接真实存储后端
  bool get isPersistent => false;

  Future<void> init() async {}

  String? read(String key) => _memory[key];

  Future<void> write(String key, String value) async {
    _memory[key] = value;
  }

  Future<void> remove(String key) async {
    _memory.remove(key);
  }

  Future<void> clear() async {
    _memory.clear();
  }

  /// 读取 JSON 对象
  Map<String, dynamic>? readJson(String key) {
    final raw = read(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } on FormatException {
      return null;
    }
  }

  /// 写入 JSON 对象
  Future<void> writeJson(String key, Map<String, dynamic> value) =>
      write(key, jsonEncode(value));
}

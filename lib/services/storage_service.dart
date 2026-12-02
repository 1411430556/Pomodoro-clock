import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 本地持久化封装。
///
/// 启动时 [init] 把 SharedPreferences 里的数据整体读进内存，
/// 之后所有读操作都是同步的（各 controller 在构造函数里直接同步读），
/// 写操作先落内存再异步刷盘。
class StorageService {
  StorageService._();

  static final StorageService instance = StorageService._();

  final Map<String, String> _memory = {};

  SharedPreferences? _prefs;

  /// 是否已接真实存储后端
  bool get isPersistent => _prefs != null;

  /// 读取全部已存数据到内存。必须在 runApp 之前 await。
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      for (final key in prefs.getKeys()) {
        final value = prefs.getString(key);
        if (value != null) _memory[key] = value;
      }
    } catch (_) {
      // 存储不可用时退化为纯内存模式，不影响使用
      _prefs = null;
    }
  }

  String? read(String key) => _memory[key];

  Future<void> write(String key, String value) async {
    _memory[key] = value;
    await _prefs?.setString(key, value);
  }

  Future<void> remove(String key) async {
    _memory.remove(key);
    await _prefs?.remove(key);
  }

  Future<void> clear() async {
    _memory.clear();
    await _prefs?.clear();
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

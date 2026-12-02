import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/storage_service.dart';
import '../utils/time_utils.dart';

/// 番茄完成记录
class StatsController extends ChangeNotifier {
  StatsController({StorageService? storage})
    : _storage = storage ?? StorageService.instance {
    _load();
  }

  static const String _key = 'pomodoro.stats.v1';
  static const int maxRecords = 2000;
  static const int keepDays = 90;

  final StorageService _storage;
  final List<SessionRecord> _records = [];

  List<SessionRecord> get records => List.unmodifiable(_records);

  /// 今天已完成的专注数
  int get todayCount => _records
      .where((r) => r.date == todayKey && r.mode == TimerMode.focus)
      .length;

  /// 今天已专注的分钟数
  int get todayMinutes => _records
      .where((r) => r.date == todayKey && r.mode == TimerMode.focus)
      .fold(0, (sum, r) => sum + r.minutes);

  String get todayKey => dateKey(DateTime.now());

  /// 近 7 天每天的总分钟数
  List<({String date, int minutes, int count})> get lastWeek {
    final keys = recentDateKeys(7);
    return keys.map((key) {
      final dayRecords = _records.where((r) => r.date == key);
      return (
        date: key,
        minutes: dayRecords.fold(0, (sum, r) => sum + r.minutes),
        count: dayRecords.length,
      );
    }).toList();
  }

  /// 连续打卡天数
  int get streak {
    final days = _records.map((r) => r.date).toSet();
    if (days.isEmpty) return 0;

    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day, 12);
    // 今天还没记录时，从昨天开始数
    if (!days.contains(dateKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!days.contains(dateKey(cursor))) return 0;
    }

    var count = 0;
    while (days.contains(dateKey(cursor))) {
      count += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  /// 最近完成记录，按时间倒序
  List<SessionRecord> recent({int limit = 12}) {
    final sorted = List<SessionRecord>.of(_records)
      ..sort((a, b) => b.at.compareTo(a.at));
    return sorted.take(limit).toList();
  }

  void push(SessionRecord record) {
    _records.add(record);
    _prune();
    _persist();
    notifyListeners();
  }

  void clear() {
    _records.clear();
    _persist();
    notifyListeners();
  }

  void _prune() {
    final cutoff = dateKey(
      DateTime.now().subtract(const Duration(days: keepDays)),
    );
    _records.removeWhere((r) => r.date.compareTo(cutoff) < 0);
    if (_records.length > maxRecords) {
      _records.removeRange(0, _records.length - maxRecords);
    }
  }

  void _load() {
    final stored = _storage.readJson(_key);
    final list = stored?['records'];
    if (list is! List) return;
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        _records.add(SessionRecord.fromJson(item));
      }
    }
  }

  void _persist() {
    _storage.writeJson(_key, {
      'records': _records.map((r) => r.toJson()).toList(),
    });
  }
}

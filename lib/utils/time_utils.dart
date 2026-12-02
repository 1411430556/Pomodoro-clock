/// 时间与日期工具
library;

import 'dart:math';

import '../models/models.dart';

/// 各阶段的标题与副标题
class ModeMeta {
  const ModeMeta(this.label, this.hint, this.shortLabel);

  final String label;
  final String hint;
  final String shortLabel;

  static ModeMeta of(TimerMode mode) => switch (mode) {
    TimerMode.focus => const ModeMeta('专注', '把注意力收回来', '专注'),
    TimerMode.shortBreak => const ModeMeta('短休息', '起身活动一下', '短休'),
    TimerMode.longBreak => const ModeMeta('长休息', '好好放松一会儿', '长休'),
  };
}

/// 两位补零
String pad2(int value) => value.toString().padLeft(2, '0');

/// 把毫秒拆成分钟与秒。用 ceil 保证「还剩 0.4 秒」显示成 00:01 而不是 00:00
(int minutes, int seconds) splitMs(int ms) {
  final totalSeconds = (ms / 1000).ceil();
  return (totalSeconds ~/ 60, totalSeconds % 60);
}

/// 本地日期 YYYY-MM-DD
String dateKey(DateTime time) =>
    '${time.year}-${pad2(time.month)}-${pad2(time.day)}';

/// 最近 n 天的日期键，从今天往前数。基准取 12:00 规避夏令时边界
List<String> recentDateKeys(int count) {
  final now = DateTime.now();
  final base = DateTime(now.year, now.month, now.day, 12);
  return List.generate(count, (i) {
    final day = base.subtract(Duration(days: count - 1 - i));
    return dateKey(day);
  });
}

/// 周几的短标签
String weekdayShort(String yyyyMmDd) {
  final parts = yyyyMmDd.split('-');
  if (parts.length != 3) return '';
  final date = DateTime(
    int.tryParse(parts[0]) ?? 2000,
    int.tryParse(parts[1]) ?? 1,
    int.tryParse(parts[2]) ?? 1,
  );
  return const ['一', '二', '三', '四', '五', '六', '日'][date.weekday - 1];
}

/// 时钟格式 HH:MM
String formatClock(int timestamp) {
  final time = DateTime.fromMillisecondsSinceEpoch(timestamp);
  return '${pad2(time.hour)}:${pad2(time.minute)}';
}

/// 生成一个足够唯一的 id
String uid() {
  final random = Random();
  final now = DateTime.now().microsecondsSinceEpoch;
  return '$now-${random.nextInt(0xFFFFFF).toRadixString(16)}';
}

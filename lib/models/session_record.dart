import 'timer_mode.dart';

/// 一次完成的番茄记录
class SessionRecord {
  SessionRecord({
    required this.date,
    required this.at,
    required this.mode,
    required this.taskId,
    required this.minutes,
  });

  /// 本地日期 YYYY-MM-DD
  final String date;

  /// 完成时间戳
  final int at;
  final TimerMode mode;
  final String? taskId;

  /// 该番茄实际时长（分钟）
  final int minutes;

  Map<String, dynamic> toJson() => {
    'date': date,
    'at': at,
    'mode': mode.storageKey,
    'taskId': taskId,
    'minutes': minutes,
  };

  static SessionRecord fromJson(Map<String, dynamic> json) {
    return SessionRecord(
      date: json['date'] as String? ?? '',
      at: (json['at'] as num?)?.toInt() ?? 0,
      mode: TimerMode.fromKey(json['mode'] as String?),
      taskId: json['taskId'] as String?,
      minutes: (json['minutes'] as num?)?.toInt() ?? 0,
    );
  }
}

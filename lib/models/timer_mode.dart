/// 阶段类型
enum TimerMode {
  focus,
  shortBreak,
  longBreak;

  String get storageKey => switch (this) {
    TimerMode.focus => 'focus',
    TimerMode.shortBreak => 'short',
    TimerMode.longBreak => 'long',
  };

  static TimerMode fromKey(String? key) => switch (key) {
    'short' => TimerMode.shortBreak,
    'long' => TimerMode.longBreak,
    _ => TimerMode.focus,
  };
}

/// 阶段结束事件
class FinishInfo {
  const FinishInfo({
    required this.finished,
    required this.next,
    required this.minutes,
    required this.wasFocus,
    required this.skipped,
  });

  /// 刚刚结束的阶段
  final TimerMode finished;

  /// 即将进入的阶段
  final TimerMode next;

  /// 结束阶段的实际时长（分钟）
  final int minutes;

  /// 本次是否为专注阶段
  final bool wasFocus;

  /// 用户主动跳过，而非自然走完
  final bool skipped;
}

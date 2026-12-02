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

/// 视觉主题
enum AppThemeMode {
  neon,
  morandi;

  static AppThemeMode fromKey(String? key) =>
      key == 'morandi' ? AppThemeMode.morandi : AppThemeMode.neon;
}

/// 底部导航分页
enum AppTab { timer, tasks, stats }

/// 任务
class Task {
  Task({
    required this.id,
    required this.title,
    required this.estimate,
    required this.done,
    required this.completed,
    required this.createdAt,
  });

  final String id;
  final String title;
  final int estimate;
  final int done;
  final bool completed;
  final int createdAt;

  Task copyWith({
    String? title,
    int? estimate,
    int? done,
    bool? completed,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      estimate: estimate ?? this.estimate,
      done: done ?? this.done,
      completed: completed ?? this.completed,
      createdAt: createdAt,
    );
  }
}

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

/// 用户设置
class Settings {
  const Settings({
    this.focusMinutes = 25,
    this.shortMinutes = 5,
    this.longMinutes = 15,
    this.longEvery = 4,
    this.autoStartBreak = true,
    this.autoStartFocus = false,
    this.soundOn = true,
    this.vibrateOn = true,
    this.notifyOn = false,
    this.theme = AppThemeMode.neon,
  });

  final int focusMinutes;
  final int shortMinutes;
  final int longMinutes;

  /// 每几个番茄进入一次长休息
  final int longEvery;
  final bool autoStartBreak;
  final bool autoStartFocus;
  final bool soundOn;
  final bool vibrateOn;
  final bool notifyOn;
  final AppThemeMode theme;

  int minutesFor(TimerMode mode) => switch (mode) {
    TimerMode.focus => focusMinutes,
    TimerMode.shortBreak => shortMinutes,
    TimerMode.longBreak => longMinutes,
  };

  Settings copyWith({
    int? focusMinutes,
    int? shortMinutes,
    int? longMinutes,
    int? longEvery,
    bool? autoStartBreak,
    bool? autoStartFocus,
    bool? soundOn,
    bool? vibrateOn,
    bool? notifyOn,
    AppThemeMode? theme,
  }) {
    return Settings(
      focusMinutes: focusMinutes ?? this.focusMinutes,
      shortMinutes: shortMinutes ?? this.shortMinutes,
      longMinutes: longMinutes ?? this.longMinutes,
      longEvery: longEvery ?? this.longEvery,
      autoStartBreak: autoStartBreak ?? this.autoStartBreak,
      autoStartFocus: autoStartFocus ?? this.autoStartFocus,
      soundOn: soundOn ?? this.soundOn,
      vibrateOn: vibrateOn ?? this.vibrateOn,
      notifyOn: notifyOn ?? this.notifyOn,
      theme: theme ?? this.theme,
    );
  }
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

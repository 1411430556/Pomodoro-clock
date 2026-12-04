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
  morandi,
  sakura;

  /// 未保存过主题时使用莫兰迪奶油；已保存的值保持原样
  static AppThemeMode fromKey(String? key) => switch (key) {
    'neon' => AppThemeMode.neon,
    'sakura' => AppThemeMode.sakura,
    _ => AppThemeMode.morandi,
  };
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

  Task copyWith({String? title, int? estimate, int? done, bool? completed}) {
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
    this.focusSeconds = 0,
    this.shortMinutes = 5,
    this.shortSeconds = 0,
    this.longMinutes = 15,
    this.longSeconds = 0,
    this.longEvery = 4,
    this.autoStartBreak = true,
    this.autoStartFocus = false,
    this.soundOn = true,
    this.vibrateOn = true,
    this.notifyOn = false,
    this.theme = AppThemeMode.morandi,
  });

  final int focusMinutes;
  final int focusSeconds;
  final int shortMinutes;
  final int shortSeconds;
  final int longMinutes;
  final int longSeconds;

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

  int secondsFor(TimerMode mode) => switch (mode) {
    TimerMode.focus => focusSeconds,
    TimerMode.shortBreak => shortSeconds,
    TimerMode.longBreak => longSeconds,
  };

  /// 当前阶段的总时长
  Duration durationFor(TimerMode mode) =>
      Duration(minutes: minutesFor(mode), seconds: secondsFor(mode));

  /// 主界面滚轮允许的分钟上限，长休息可以更长
  static int maxMinutesFor(TimerMode mode) => switch (mode) {
    TimerMode.focus => 90,
    TimerMode.shortBreak => 30,
    TimerMode.longBreak => 60,
  };

  /// 一次写入某个阶段的分钟与秒
  Settings withDuration(
    TimerMode mode, {
    required int minutes,
    int seconds = 0,
  }) {
    final m = minutes.clamp(0, maxMinutesFor(mode));
    final s = seconds.clamp(0, 59);
    return switch (mode) {
      TimerMode.focus => copyWith(focusMinutes: m, focusSeconds: s),
      TimerMode.shortBreak => copyWith(shortMinutes: m, shortSeconds: s),
      TimerMode.longBreak => copyWith(longMinutes: m, longSeconds: s),
    };
  }

  Settings copyWith({
    int? focusMinutes,
    int? focusSeconds,
    int? shortMinutes,
    int? shortSeconds,
    int? longMinutes,
    int? longSeconds,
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
      focusSeconds: focusSeconds ?? this.focusSeconds,
      shortMinutes: shortMinutes ?? this.shortMinutes,
      shortSeconds: shortSeconds ?? this.shortSeconds,
      longMinutes: longMinutes ?? this.longMinutes,
      longSeconds: longSeconds ?? this.longSeconds,
      longEvery: longEvery ?? this.longEvery,
      autoStartBreak: autoStartBreak ?? this.autoStartBreak,
      autoStartFocus: autoStartFocus ?? this.autoStartFocus,
      soundOn: soundOn ?? this.soundOn,
      vibrateOn: vibrateOn ?? this.vibrateOn,
      notifyOn: notifyOn ?? this.notifyOn,
      theme: theme ?? this.theme,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is Settings &&
        other.focusMinutes == focusMinutes &&
        other.focusSeconds == focusSeconds &&
        other.shortMinutes == shortMinutes &&
        other.shortSeconds == shortSeconds &&
        other.longMinutes == longMinutes &&
        other.longSeconds == longSeconds &&
        other.longEvery == longEvery &&
        other.autoStartBreak == autoStartBreak &&
        other.autoStartFocus == autoStartFocus &&
        other.soundOn == soundOn &&
        other.vibrateOn == vibrateOn &&
        other.notifyOn == notifyOn &&
        other.theme == theme;
  }

  @override
  int get hashCode => Object.hash(
    focusMinutes,
    focusSeconds,
    shortMinutes,
    shortSeconds,
    longMinutes,
    longSeconds,
    longEvery,
    autoStartBreak,
    autoStartFocus,
    soundOn,
    vibrateOn,
    notifyOn,
    theme,
  );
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

import 'timer_mode.dart';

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

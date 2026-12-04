import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/storage_service.dart';

/// 用户设置。变更后立即持久化并通知监听者。
class SettingsController extends ChangeNotifier {
  SettingsController({StorageService? storage})
    : _storage = storage ?? StorageService.instance {
    // 1.2.0 及更早的版本用 v1 这个 key，且没有秒字段；
    // 优先读新 key，读不到再回退到旧 key，避免升级后用户设置被重置。
    final stored = _storage.readJson(_key) ?? _storage.readJson(_legacyKey);
    if (stored != null) {
      _settings = Settings(
        focusMinutes: (stored['focusMinutes'] as num?)?.toInt() ?? 25,
        focusSeconds: (stored['focusSeconds'] as num?)?.toInt() ?? 0,
        shortMinutes: (stored['shortMinutes'] as num?)?.toInt() ?? 5,
        shortSeconds: (stored['shortSeconds'] as num?)?.toInt() ?? 0,
        longMinutes: (stored['longMinutes'] as num?)?.toInt() ?? 15,
        longSeconds: (stored['longSeconds'] as num?)?.toInt() ?? 0,
        longEvery: (stored['longEvery'] as num?)?.toInt() ?? 4,
        autoStartBreak: stored['autoStartBreak'] as bool? ?? true,
        autoStartFocus: stored['autoStartFocus'] as bool? ?? false,
        soundOn: stored['soundOn'] as bool? ?? true,
        vibrateOn: stored['vibrateOn'] as bool? ?? true,
        notifyOn: stored['notifyOn'] as bool? ?? false,
        theme: AppThemeMode.fromKey(stored['theme'] as String?),
      );
    }
  }

  static const String _key = 'pomodoro.settings.v2';
  static const String _legacyKey = 'pomodoro.settings.v1';

  final StorageService _storage;
  Settings _settings = const Settings();

  Settings get settings => _settings;

  int minutesFor(TimerMode mode) => _settings.minutesFor(mode);

  void patch(Settings next) {
    if (_settings == next) return;
    _settings = next;
    _persist();
    notifyListeners();
  }

  /// 主界面滚轮调时用：直接写入当前阶段的分钟与秒。
  void setDuration(
    TimerMode mode, {
    required int minutes,
    required int seconds,
  }) {
    patch(_settings.withDuration(mode, minutes: minutes, seconds: seconds));
  }

  void reset() {
    _settings = const Settings();
    _persist();
    notifyListeners();
  }

  void toggleTheme() {
    const themes = AppThemeMode.values;
    patch(
      _settings.copyWith(
        theme: themes[(_settings.theme.index + 1) % themes.length],
      ),
    );
  }

  void _persist() {
    _storage.writeJson(_key, {
      'focusMinutes': _settings.focusMinutes,
      'focusSeconds': _settings.focusSeconds,
      'shortMinutes': _settings.shortMinutes,
      'shortSeconds': _settings.shortSeconds,
      'longMinutes': _settings.longMinutes,
      'longSeconds': _settings.longSeconds,
      'longEvery': _settings.longEvery,
      'autoStartBreak': _settings.autoStartBreak,
      'autoStartFocus': _settings.autoStartFocus,
      'soundOn': _settings.soundOn,
      'vibrateOn': _settings.vibrateOn,
      'notifyOn': _settings.notifyOn,
      'theme': _settings.theme.name,
    });
  }
}

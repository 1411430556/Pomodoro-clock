import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/storage_service.dart';

/// 用户设置。变更后立即持久化并通知监听者。
class SettingsController extends ChangeNotifier {
  SettingsController({StorageService? storage})
    : _storage = storage ?? StorageService.instance {
    final stored = _storage.readJson(_key);
    if (stored != null) {
      _settings = Settings(
        focusMinutes: (stored['focusMinutes'] as num?)?.toInt() ?? 25,
        shortMinutes: (stored['shortMinutes'] as num?)?.toInt() ?? 5,
        longMinutes: (stored['longMinutes'] as num?)?.toInt() ?? 15,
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

  static const String _key = 'pomodoro.settings.v1';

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

  void reset() {
    _settings = const Settings();
    _persist();
    notifyListeners();
  }

  void toggleTheme() {
    patch(
      _settings.copyWith(
        theme: _settings.theme == AppThemeMode.neon
            ? AppThemeMode.morandi
            : AppThemeMode.neon,
      ),
    );
  }

  void _persist() {
    _storage.writeJson(_key, {
      'focusMinutes': _settings.focusMinutes,
      'shortMinutes': _settings.shortMinutes,
      'longMinutes': _settings.longMinutes,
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

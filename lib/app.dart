import 'dart:async';

import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'models/models.dart';
import 'screens/shell.dart';
import 'services/audio_service.dart';
import 'sheets/settings_sheet.dart';
import 'state/settings_controller.dart';
import 'state/stats_controller.dart';
import 'state/tasks_controller.dart';
import 'state/timer_controller.dart';
import 'state/ui_controller.dart';
import 'state/update_controller.dart';
import 'theme/app_theme.dart';
import 'theme/mode_palette.dart';
import 'widgets/toast.dart';

/// 应用根组件
class PomodoroApp extends StatefulWidget {
  const PomodoroApp({super.key});

  @override
  State<PomodoroApp> createState() => _PomodoroAppState();
}

class _PomodoroAppState extends State<PomodoroApp> {
  late final SettingsController _settings;
  late final StatsController _stats;
  late final TasksController _tasks;
  late final TimerController _timer;
  late final UiController _ui;
  late final UpdateController _update;

  Timer? _toastTimer;

  /// State.context 位于 MaterialApp 之上，拿不到 Navigator，
  /// showModalBottomSheet 会同步抛 "No Navigator widget found" 而被静默吞掉，
  /// 表现为「点设置没反应」。这里用 navigatorKey 取到 MaterialApp 内部的 context。
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _settings = SettingsController();
    _stats = StatsController();
    _tasks = TasksController();
    _timer = TimerController(settings: _settings, stats: _stats, tasks: _tasks);
    _ui = UiController();
    _update = UpdateController();

    AudioService.instance.configure(
      soundOn: _settings.settings.soundOn,
      vibrateOn: _settings.settings.vibrateOn,
    );
    _settings.addListener(_onSettingsChanged);
    _timer.addFinishHandler(_handleFinish);

    // 启动后静默检查更新（24 小时内最多一次），并把"刚更新完"的版本提示一次
    _update.initialize().then((_) {
      if (!mounted) return;
      _update.autoCheck();
      final updated = _update.takeJustUpdated();
      if (updated != null) _showToast('已更新到 v$updated');
    });
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _settings.removeListener(_onSettingsChanged);
    _timer.removeFinishHandler(_handleFinish);
    _timer.dispose();
    _settings.dispose();
    _stats.dispose();
    _tasks.dispose();
    _ui.dispose();
    _update.dispose();
    super.dispose();
  }

  /// 设置变化时：同步音效开关，并让计时页的时长立即跟随新设置。
  void _onSettingsChanged() {
    AudioService.instance.configure(
      soundOn: _settings.settings.soundOn,
      vibrateOn: _settings.settings.vibrateOn,
    );
    _timer.refreshDuration();
  }

  void _handleFinish(FinishInfo info) {
    if (info.skipped) {
      // 跳过是用户主动放弃，不播完成音、不提示"完成"；任务累加由 TimerController.finish() 负责
      _showToast('已跳过');
    } else {
      AudioService.instance.playChime(emphasis: info.wasFocus);
      _showToast(info.wasFocus ? '专注完成，休息一下' : '休息结束，继续加油');
    }

    final next = info.next;
    final shouldAuto = switch (next) {
      TimerMode.focus => _settings.settings.autoStartFocus,
      _ => _settings.settings.autoStartBreak,
    };
    if (shouldAuto) _timer.start();
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    _ui.showToast(message);
    _toastTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) _ui.clearToast();
    });
  }

  void _openSettings() {
    final navigatorContext = _navigatorKey.currentContext;
    if (navigatorContext == null) return;
    // 打开设置即视为已看到更新提醒，同一版本不再重复亮红点
    _update.markSeen();
    showModalBottomSheet<void>(
      context: navigatorContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => SettingsSheet(
        settings: _settings,
        update: _update,
        onToast: _showToast,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: _settings,
      timer: _timer,
      tasks: _tasks,
      stats: _stats,
      ui: _ui,
      update: _update,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          _settings,
          _timer,
          _tasks,
          _stats,
          _ui,
          _update,
        ]),
        builder: (context, _) {
          final themeMode = _settings.settings.theme;
          final mode = _timer.mode;
          final palette = ModePalette.of(themeMode, mode);

          return PaletteScope(
            palette: palette,
            mode: mode,
            themeMode: themeMode,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              navigatorKey: _navigatorKey,
              theme: AppTheme.build(palette),
              // 提示条放在 Navigator 之上，底部面板（设置、检查更新）打开时也能盖在面板上显示
              builder: (context, child) => Stack(
                children: [
                  ?child,
                  if (_ui.toast != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: MediaQuery.paddingOf(context).bottom + 96,
                      child: Center(
                        child: ToastPill(
                          message: _ui.toast!,
                          palette: palette,
                        ),
                      ),
                    ),
                ],
              ),
              home: Shell(
                palette: palette,
                themeMode: themeMode,
                mode: mode,
                tab: _ui.tab,
                timer: _timer,
                tasks: _tasks,
                stats: _stats,
                settings: _settings,
                onTabChanged: _ui.setTab,
                onOpenSettings: _openSettings,
                onToast: _showToast,
              ),
            ),
          );
        },
      ),
    );
  }
}


import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/models.dart';
import '../state/settings_controller.dart';
import '../state/stats_controller.dart';
import '../state/tasks_controller.dart';
import '../state/timer_controller.dart';
import '../theme/app_theme.dart';
import '../theme/mode_palette.dart';
import '../widgets/aurora_background.dart';
import '../widgets/mode_tabs.dart';
import 'stats_screen.dart';
import 'task_screen.dart';
import 'timer_screen.dart';

/// 应用主壳：极光背景、三页切换与底部导航
class Shell extends StatelessWidget {
  const Shell({
    super.key,
    required this.palette,
    required this.themeMode,
    required this.mode,
    required this.tab,
    required this.timer,
    required this.tasks,
    required this.stats,
    required this.settings,
    required this.onTabChanged,
    required this.onOpenSettings,
    required this.onToast,
  });

  final Palette palette;
  final AppThemeMode themeMode;
  final TimerMode mode;
  final AppTab tab;
  final TimerController timer;
  final TasksController tasks;
  final StatsController stats;
  final SettingsController settings;
  final ValueChanged<AppTab> onTabChanged;
  final VoidCallback onOpenSettings;
  final ValueChanged<String> onToast;

  @override
  Widget build(BuildContext context) {
    final update = AppScope.of(context).update;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AuroraBackground(
        palette: palette,
        child: AnimatedTheme(
          data: AppTheme.build(palette),
          child: Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: AppMetrics.easeOut,
                      switchInCurve: AppMetrics.easeOutCurve,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) {
                        final offset = Tween<Offset>(
                          begin: const Offset(0, 0.03),
                          end: Offset.zero,
                        ).animate(animation);
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: offset,
                            child: child,
                          ),
                        );
                      },
                      child: switch (tab) {
                        AppTab.timer => TimerScreen(
                          key: const ValueKey('timer'),
                          timer: timer,
                          stats: stats,
                          settings: settings,
                          tasks: tasks,
                          hasUpdate: update.hasUnseenUpdate,
                          onOpenSettings: onOpenSettings,
                          onOpenTasks: () => onTabChanged(AppTab.tasks),
                        ),
                        AppTab.tasks => TaskScreen(
                          key: const ValueKey('tasks'),
                          tasks: tasks,
                          timer: timer,
                          onToast: onToast,
                        ),
                        AppTab.stats => StatsScreen(
                          key: const ValueKey('stats'),
                          stats: stats,
                        ),
                      },
                    ),
                  ),
                  BottomNav(current: tab, onChanged: onTabChanged),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

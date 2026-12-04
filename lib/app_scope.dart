import 'package:flutter/material.dart';

import 'models/models.dart';
import 'state/settings_controller.dart';
import 'state/stats_controller.dart';
import 'state/tasks_controller.dart';
import 'state/timer_controller.dart';
import 'state/ui_controller.dart';
import 'state/update_controller.dart';

/// 全局依赖容器。用 InheritedWidget 手写，避免引入状态管理库。
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.settings,
    required this.timer,
    required this.tasks,
    required this.stats,
    required this.ui,
    required this.update,
    required super.child,
  });

  final SettingsController settings;
  final TimerController timer;
  final TasksController tasks;
  final StatsController stats;
  final UiController ui;
  final UpdateController update;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 未挂载');
    return scope!;
  }

  /// 只取引用、不订阅变更（用于回调里读最新值）
  static AppScope read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 未挂载');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}

/// 监听多个 ChangeNotifier 并重建
class ListenableBuilder2<A extends Listenable, B extends Listenable>
    extends StatelessWidget {
  const ListenableBuilder2({
    super.key,
    required this.first,
    required this.second,
    required this.builder,
  });

  final A first;
  final B second;
  final Widget Function(BuildContext context) builder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([first, second]),
      builder: (context, _) => builder(context),
    );
  }
}

/// 模式与主题的组合配色快捷读取
extension PaletteContext on BuildContext {
  /// 从 AppScope 读设置里的主题
  AppThemeMode get themeMode => AppScope.of(this).settings.settings.theme;
}

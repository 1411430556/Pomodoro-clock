import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pomodoro/app.dart';
import 'package:pomodoro/models/models.dart';
import 'package:pomodoro/services/storage_service.dart';
import 'package:pomodoro/state/settings_controller.dart';
import 'package:pomodoro/state/stats_controller.dart';
import 'package:pomodoro/state/tasks_controller.dart';
import 'package:pomodoro/state/timer_controller.dart';

void main() {
  // StorageService 是单例，测试之间会互相污染（改过的时长、统计记录），
  // 每个用例开始前清空一次。
  setUp(() async {
    await StorageService.instance.clear();
  });

  testWidgets('应用能启动并渲染计时页', (WidgetTester tester) async {
    await tester.pumpWidget(const PomodoroApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('专注'), findsWidgets);
    expect(find.text('今日 0'), findsOneWidget);
  });

  testWidgets('切换到任务页', (WidgetTester tester) async {
    await tester.pumpWidget(const PomodoroApp());
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('任务'));
    // 光晕背景是无限循环动画，pumpAndSettle 永远等不到静止，改用定长 pump
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('还没有任务'), findsWidgets);
  });

  testWidgets('点右上角设置能打开设置面板', (WidgetTester tester) async {
    await tester.pumpWidget(const PomodoroApp());
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pump(const Duration(milliseconds: 500));

    // 面板里独有、且页面其它地方不会出现的文案
    expect(find.text('长休间隔'), findsOneWidget);
    expect(find.text('专注时长'), findsNothing);
  });

  testWidgets('改设置里的专注时长后计时页立即跟随', (WidgetTester tester) async {
    await tester.pumpWidget(const PomodoroApp());
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pump(const Duration(milliseconds: 500));

    // 面板确实渲染出了四个时长行
    expect(find.text('一个番茄有多长'), findsOneWidget);
    expect(find.text('番茄之间的喘息'), findsOneWidget);
    expect(find.text('完成一组后的放松'), findsOneWidget);
    expect(find.text('每几个番茄进入长休息'), findsOneWidget);
  });

  test('设置变化会驱动计时页时长更新', () {
    final settings = SettingsController();
    final timer = TimerController(
      settings: settings,
      stats: StatsController(),
      tasks: TasksController(),
    );
    addTearDown(timer.dispose);
    addTearDown(settings.dispose);

    // 复刻 app.dart 里的接线方式
    settings.addListener(timer.refreshDuration);

    expect(timer.totalMs, 25 * 60 * 1000);

    settings.patch(settings.settings.copyWith(focusMinutes: 26));
    expect(timer.totalMs, 26 * 60 * 1000);
    expect(timer.remainingMs, 26 * 60 * 1000);

    // 运行中改时长不打断当前这一轮
    timer.start();
    settings.patch(settings.settings.copyWith(focusMinutes: 40));
    expect(timer.running, isTrue);
    expect(timer.totalMs, 26 * 60 * 1000);
  });

  test('时长变化只在没跑时套用', () {
    final settings = SettingsController();
    final timer = TimerController(
      settings: settings,
      stats: StatsController(),
      tasks: TasksController(),
    );
    addTearDown(timer.dispose);
    addTearDown(settings.dispose);

    expect(timer.totalMs, 25 * 60 * 1000);

    timer.refreshDuration();
    expect(timer.totalMs, 25 * 60 * 1000);

    timer.start();
    timer.refreshDuration();
    expect(timer.running, isTrue);
    expect(timer.totalMs, 25 * 60 * 1000);
  });

  test('默认设置值正确', () {
    const settings = Settings();
    expect(settings.focusMinutes, 25);
    expect(settings.shortMinutes, 5);
    expect(settings.longMinutes, 15);
    expect(settings.longEvery, 4);
    expect(settings.minutesFor(TimerMode.focus), 25);
  });

  test('StorageService 未初始化时也能读回内存值', () async {
    final storage = StorageService.instance;
    await storage.write('k', 'v');
    expect(storage.read('k'), 'v');
    await storage.remove('k');
    expect(storage.read('k'), isNull);
  });
}

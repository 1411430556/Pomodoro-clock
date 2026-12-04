import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pomodoro/app.dart';
import 'package:pomodoro/models/models.dart';
import 'package:pomodoro/services/storage_service.dart';
import 'package:pomodoro/state/settings_controller.dart';
import 'package:pomodoro/state/stats_controller.dart';
import 'package:pomodoro/state/tasks_controller.dart';
import 'package:pomodoro/state/timer_controller.dart';
import 'package:pomodoro/theme/mode_palette.dart';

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

  testWidgets('设置面板里不再有单独的时长调整，只有长休间隔', (WidgetTester tester) async {
    await tester.pumpWidget(const PomodoroApp());
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('长休间隔'), findsOneWidget);
    // 三个时长已经移到主界面的滚轮里，设置面板不应该再出现
    expect(find.text('一个番茄有多长'), findsNothing);
    expect(find.text('番茄之间的喘息'), findsNothing);
    expect(find.text('完成一组后的放松'), findsNothing);
  });

  testWidgets('点时间数字弹出滚轮调时', (WidgetTester tester) async {
    await tester.pumpWidget(const PomodoroApp());
    await tester.pump(const Duration(milliseconds: 100));

    // 未运行时中间的数字可以点
    expect(find.text('点击调整时长'), findsOneWidget);
    await tester.tap(find.text('点击调整时长'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('调整专注时长'), findsOneWidget);
    expect(find.text('确定'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
  });

  test('滚轮结果写回设置并驱动计时页', () {
    final settings = SettingsController();
    final timer = TimerController(
      settings: settings,
      stats: StatsController(),
      tasks: TasksController(),
    );
    addTearDown(timer.dispose);
    addTearDown(settings.dispose);

    settings.addListener(timer.refreshDuration);

    settings.setDuration(TimerMode.focus, minutes: 12, seconds: 30);
    expect(settings.settings.focusMinutes, 12);
    expect(settings.settings.focusSeconds, 30);
    expect(timer.totalMs, 12 * 60 * 1000 + 30 * 1000);
  });

  test('秒数参与总时长计算', () {
    const settings = Settings(focusMinutes: 1, focusSeconds: 45);
    expect(settings.durationFor(TimerMode.focus).inSeconds, 105);
    expect(settings.durationFor(TimerMode.shortBreak).inSeconds, 300);
  });

  test('时长写入会按阶段上限截断', () {
    const settings = Settings();
    // 短休息上限 30 分钟，秒数上限 59
    final next = settings.withDuration(
      TimerMode.shortBreak,
      minutes: 99,
      seconds: 99,
    );
    expect(next.shortMinutes, 30);
    expect(next.shortSeconds, 59);
  });

  test('旧版设置数据能读到新版本', () async {
    // 模拟 1.2.0 留下的 v1 数据：没有秒字段
    await StorageService.instance.writeJson('pomodoro.settings.v1', {
      'focusMinutes': 40,
      'shortMinutes': 7,
      'longMinutes': 20,
      'longEvery': 3,
      'theme': 'morandi',
    });

    final settings = SettingsController();
    addTearDown(settings.dispose);

    expect(settings.settings.focusMinutes, 40);
    expect(settings.settings.focusSeconds, 0);
    expect(settings.settings.shortMinutes, 7);
    expect(settings.settings.longEvery, 3);
    expect(settings.settings.theme, AppThemeMode.morandi);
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
    // 首次打开默认莫兰迪奶油主题
    expect(settings.theme, AppThemeMode.morandi);
    expect(AppThemeMode.fromKey(null), AppThemeMode.morandi);
    expect(AppThemeMode.fromKey('neon'), AppThemeMode.neon);
    expect(AppThemeMode.fromKey('sakura'), AppThemeMode.sakura);
  });

  test('主题选择会持久化，重启后仍是用户选择的主题', () {
    final storage = StorageService.instance;

    // 首次安装没有存储记录，使用莫兰迪
    final first = SettingsController(storage: storage);
    expect(first.settings.theme, AppThemeMode.morandi);

    // 用户切到霓虹后应写入本地
    first.patch(first.settings.copyWith(theme: AppThemeMode.neon));

    // 模拟重启：重新读取存储，应保留用户选择而不是回到默认值
    final reopened = SettingsController(storage: storage);
    expect(reopened.settings.theme, AppThemeMode.neon);

    // 再切回莫兰迪也应同样保留
    reopened.patch(reopened.settings.copyWith(theme: AppThemeMode.morandi));
    expect(
      SettingsController(storage: storage).settings.theme,
      AppThemeMode.morandi,
    );

    // 切到第三套樱花粉也应保留
    final third = SettingsController(storage: storage);
    third.patch(third.settings.copyWith(theme: AppThemeMode.sakura));
    expect(
      SettingsController(storage: storage).settings.theme,
      AppThemeMode.sakura,
    );
  });

  test('三套主题都能生成三个阶段配色', () {
    for (final theme in AppThemeMode.values) {
      for (final mode in TimerMode.values) {
        final palette = ModePalette.of(theme, mode);
        expect(palette.gradientColors, hasLength(3));
        // 只有霓虹是深色，莫兰迪与樱花粉都是浅色
        expect(palette.isDark, theme == AppThemeMode.neon);
      }
    }
  });

  test('StorageService 未初始化时也能读回内存值', () async {
    final storage = StorageService.instance;
    await storage.write('k', 'v');
    expect(storage.read('k'), 'v');
    await storage.remove('k');
    expect(storage.read('k'), isNull);
  });
}

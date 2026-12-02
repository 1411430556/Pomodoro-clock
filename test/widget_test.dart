import 'package:flutter_test/flutter_test.dart';
import 'package:pomodoro/app.dart';
import 'package:pomodoro/models/models.dart';

void main() {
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

  test('默认设置值正确', () {
    const settings = Settings();
    expect(settings.focusMinutes, 25);
    expect(settings.shortMinutes, 5);
    expect(settings.longMinutes, 15);
    expect(settings.longEvery, 4);
    expect(settings.minutesFor(TimerMode.focus), 25);
  });
}

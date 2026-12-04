import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pomodoro/models/models.dart';
import 'package:pomodoro/theme/app_theme.dart';
import 'package:pomodoro/theme/mode_palette.dart';
import 'package:pomodoro/widgets/markdown_view.dart';

void main() {
  testWidgets('Release 正文按 Markdown 渲染，不显示原始标记', (tester) async {
    final palette = ModePalette.of(AppThemeMode.morandi, TimerMode.focus);

    await tester.pumpWidget(
      MaterialApp(
        home: PaletteScope(
          palette: palette,
          mode: TimerMode.focus,
          themeMode: AppThemeMode.morandi,
          child: Scaffold(
            body: SingleChildScrollView(
              child: MarkdownView(
                markdown:
                    '## 番茄钟 v1.5.0\n\n### 新增\n\n'
                    '- 第三套主题 `sakura`\n'
                    '- **默认**主题调整\n\n'
                    '---\n\n'
                    '下载 `pomodoro-1.5.0.apk` 直接安装。',
                palette: palette,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('###', findRichText: true), findsNothing);
    expect(find.textContaining('## ', findRichText: true), findsNothing);
    expect(find.textContaining('新增', findRichText: true), findsOneWidget);
    expect(
      find.textContaining('第三套主题 sakura', findRichText: true),
      findsOneWidget,
    );
  });
}

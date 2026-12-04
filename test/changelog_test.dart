import 'package:flutter_test/flutter_test.dart';
import 'package:pomodoro/utils/changelog.dart';

const _markdown = '''
# 更新日志

## [1.5.1] - 2026-12-04

### 新增

- 无更新卡片增加「重新检查」按钮

## [1.5.0] - 2026-12-04

### 新增

- 第三套内置主题「樱花粉」
''';

void main() {
  test('按版本号截取小节，且不会带上下一个版本的内容', () {
    final section = extractChangelogSection(_markdown, '1.5.1');
    expect(section, contains('重新检查'));
    expect(section, isNot(contains('樱花粉')));
  });

  test('兼容 v 前缀与 CRLF 换行', () {
    final text = _markdown.replaceAll('\n', '\r\n');
    expect(extractChangelogSection(text, 'v1.5.0'), contains('樱花粉'));
  });

  test('找不到版本或小节为空时返回 null', () {
    expect(extractChangelogSection(_markdown, '9.9.9'), isNull);
    expect(extractChangelogSection('## [1.0.0]\n\n## [0.9.0]\n- 内容', '1.0.0'), isNull);
    expect(extractChangelogSection(_markdown, ''), isNull);
  });
}

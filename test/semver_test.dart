import 'package:flutter_test/flutter_test.dart';
import 'package:pomodoro/utils/semver.dart';

void main() {
  group('SemVersion.tryParse', () {
    test('支持可选的前导 v 与 build 元数据', () {
      final version = SemVersion.tryParse('v1.4.3+7');
      expect(version, isNotNull);
      expect(version!.toString(), '1.4.3');
    });

    test('非法 tag 返回 null', () {
      expect(SemVersion.tryParse('release-2024'), isNull);
      expect(SemVersion.tryParse('1.4'), isNull);
      expect(SemVersion.tryParse(''), isNull);
    });
  });

  group('版本优先级', () {
    int compare(String a, String b) =>
        SemVersion.tryParse(a)!.compareTo(SemVersion.tryParse(b)!);

    test('按数值而不是字符串比较', () {
      expect(compare('1.4.10', '1.4.9'), greaterThan(0));
      expect(compare('1.10.0', '1.9.9'), greaterThan(0));
      expect(compare('2.0.0', '1.99.99'), greaterThan(0));
    });

    test('相同版本相等', () {
      expect(compare('v1.4.3', '1.4.3'), 0);
    });

    test('正式版高于预发布', () {
      expect(compare('1.5.0', '1.5.0-beta.1'), greaterThan(0));
      expect(compare('1.5.0-beta.1', '1.5.0'), lessThan(0));
    });

    test('预发布标识按数字大小比较', () {
      expect(compare('1.5.0-beta.10', '1.5.0-beta.2'), greaterThan(0));
      expect(compare('1.5.0-alpha', '1.5.0-beta'), lessThan(0));
    });
  });
}

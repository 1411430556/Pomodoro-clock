import 'package:flutter_test/flutter_test.dart';
import 'package:pomodoro/services/download_source.dart';

void main() {
  group('DownloadSource', () {
    final origin = Uri.parse(
      'https://github.com/1/Pomodoro-clock/releases/download/v1.5.2/pomodoro-1.5.2.apk',
    );

    test('直连保持原始地址', () {
      const source = DownloadSource(
        id: 'github',
        name: 'GitHub 官方',
        kind: DownloadSourceKind.direct,
      );
      expect(source.resolve(origin), origin);
    });

    test('前缀代理拼接原始地址', () {
      const source = DownloadSource(
        id: 'ghfast',
        name: 'ghfast 加速',
        prefix: 'https://ghfast.top/',
      );
      expect(
        source.resolve(origin).toString(),
        'https://ghfast.top/https://github.com/1/Pomodoro-clock/releases/download/v1.5.2/pomodoro-1.5.2.apk',
      );
    });

    test('前缀缺少结尾斜杠时自动补齐', () {
      const source = DownloadSource(
        id: 'custom',
        name: '自定义',
        prefix: 'https://mirror.example.com',
      );
      expect(
        source.resolve(origin).toString(),
        startsWith('https://mirror.example.com/https://github.com/'),
      );
    });

    test('默认配置以 GitHub 直连为主，其余为前缀代理', () {
      const defaults = DownloadSourceConfig.defaults;
      expect(defaults.first.kind, DownloadSourceKind.direct);
      expect(defaults.where((s) => s.enabled).length, greaterThan(1));
      for (final source in defaults.skip(1)) {
        expect(source.prefix, endsWith('/'));
        expect(source.resolve(origin).toString(), startsWith(source.prefix));
      }
    });

    test('可停用单条线路', () {
      const disabled = DownloadSource(
        id: 'off',
        name: '停用',
        prefix: 'https://off.example.com/',
        enabled: false,
      );
      expect(disabled.enabled, isFalse);
    });
  });
}

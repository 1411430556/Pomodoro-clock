import 'package:flutter/services.dart';

import '../utils/changelog.dart';

/// 读取随包内置的 CHANGELOG.md，并取指定版本的更新内容
Future<String?> loadChangelogSection(String version) async {
  final markdown = await rootBundle.loadString('CHANGELOG.md');
  return extractChangelogSection(markdown, version);
}

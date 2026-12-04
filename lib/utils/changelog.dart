import 'package:flutter/services.dart';

/// 从 CHANGELOG 的 Markdown 中截取指定版本的小节正文。
///
/// 小节以 `## [x.y.z] - 日期` 开头，到下一个二级标题前结束；找不到或内容为空时返回 null。
String? extractChangelogSection(String markdown, String version) {
  final wanted = version.trim().replaceFirst(RegExp('^[vV]'), '');
  if (wanted.isEmpty) return null;

  final lines = markdown.replaceAll('\r\n', '\n').split('\n');
  final heading = RegExp(r'^##\s+\[([^\]]+)\]');
  final collected = <String>[];
  var inside = false;

  for (final raw in lines) {
    final line = raw.trim();
    // 任何二级标题都意味着当前小节结束
    final isSection = line.startsWith('## ');
    if (isSection && inside) break;
    if (!isSection) {
      if (inside) collected.add(raw);
      continue;
    }
    final match = heading.firstMatch(line);
    if (match == null) continue;
    final name = match.group(1)!.trim().replaceFirst(RegExp('^[vV]'), '');
    inside = name == wanted;
  }

  final body = collected.join('\n').trim();
  return body.isEmpty ? null : body;
}

/// 读取随包内置的 CHANGELOG.md，并取当前安装版本的更新内容
Future<String?> loadChangelogSection(String version) async {
  final markdown = await rootBundle.loadString('CHANGELOG.md');
  return extractChangelogSection(markdown, version);
}

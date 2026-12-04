import 'package:flutter/material.dart';

import '../theme/mode_palette.dart';

/// 轻量 Markdown 渲染：只处理 GitHub Release 正文里会出现的语法。
///
/// 支持 `#`~`####` 标题、`-`/`*`/`1.` 列表、`---` 分隔线、普通段落，
/// 以及行内的 `` `code` ``、`**加粗**` 与 `[文字](链接)`（链接只着色，不跳转）。
class MarkdownView extends StatelessWidget {
  const MarkdownView({
    super.key,
    required this.markdown,
    required this.palette,
  });

  final String markdown;
  final Palette palette;

  static final RegExp _divider = RegExp(r'^(-{3,}|\*{3,}|_{3,})$');
  static final RegExp _heading = RegExp(r'^(#{1,4})\s+(.*)$');
  static final RegExp _bullet = RegExp(r'^[-*+]\s+(.*)$');
  static final RegExp _ordered = RegExp(r'^(\d+)[.)]\s+(.*)$');
  static final RegExp _inline = RegExp(
    r'(`[^`]*`|\*\*[^*]+\*\*|\[[^\]]+\]\([^)]+\))',
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _blocks(),
    );
  }

  List<Widget> _blocks() {
    final widgets = <Widget>[];
    final lines = markdown.replaceAll('\r\n', '\n').split('\n');
    final bodyStyle = TextStyle(
      fontSize: 12.5,
      height: 1.6,
      color: palette.textDim,
    );

    for (final raw in lines) {
      final text = raw.trim();
      if (text.isEmpty) continue;

      if (_divider.hasMatch(text)) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, thickness: 1, color: palette.border),
          ),
        );
        continue;
      }

      final heading = _heading.firstMatch(text);
      if (heading != null) {
        final level = heading.group(1)!.length;
        widgets.add(
          Padding(
            padding: EdgeInsets.only(top: widgets.isEmpty ? 0 : 12, bottom: 6),
            child: Text.rich(
              TextSpan(children: _spans(heading.group(2)!.trim())),
              style: _headingStyle(level),
            ),
          ),
        );
        continue;
      }

      final bullet = _bullet.firstMatch(text);
      if (bullet != null) {
        widgets.add(_listRow(bullet.group(1)!, bodyStyle, marker: '•'));
        continue;
      }

      final ordered = _ordered.firstMatch(text);
      if (ordered != null) {
        widgets.add(
          _listRow(
            ordered.group(2)!,
            bodyStyle,
            marker: '${ordered.group(1)}.',
          ),
        );
        continue;
      }

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text.rich(TextSpan(children: _spans(text)), style: bodyStyle),
        ),
      );
    }
    return widgets;
  }

  Widget _listRow(String content, TextStyle style, {required String marker}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 16,
            child: Text(
              marker,
              style: style.copyWith(color: palette.textFaint),
            ),
          ),
          Expanded(
            child: Text.rich(TextSpan(children: _spans(content)), style: style),
          ),
        ],
      ),
    );
  }

  TextStyle _headingStyle(int level) => switch (level) {
    1 => TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w700,
      color: palette.text,
    ),
    2 => TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: palette.text,
    ),
    3 => TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: palette.accent,
      letterSpacing: 0.2,
    ),
    _ => TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
      color: palette.accent,
    ),
  };

  List<InlineSpan> _spans(String text) {
    final spans = <InlineSpan>[];
    var index = 0;
    for (final match in _inline.allMatches(text)) {
      if (match.start > index) {
        spans.add(TextSpan(text: text.substring(index, match.start)));
      }
      final token = match.group(0)!;
      if (token.startsWith('`')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: TextStyle(
              fontFamily: 'monospace',
              color: palette.text,
              backgroundColor: palette.surface2,
            ),
          ),
        );
      } else if (token.startsWith('**')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else {
        // [文字](链接)：只显示文字并着色，避免再引入跳转依赖
        final label = RegExp(r'^\[([^\]]+)\]').firstMatch(token)?.group(1);
        spans.add(
          TextSpan(
            text: label ?? token,
            style: TextStyle(
              color: palette.accent,
              decoration: TextDecoration.underline,
              decorationColor: palette.accent,
            ),
          ),
        );
      }
      index = match.end;
    }
    if (index < text.length) {
      spans.add(TextSpan(text: text.substring(index)));
    }
    return spans;
  }
}

import 'package:flutter/material.dart';

/// 滚动翻牌数字
///
/// 每一位数字独立翻动：旧值向上淡出、新值自下方淡入。
class RollingTime extends StatelessWidget {
  const RollingTime({
    super.key,
    required this.text,
    required this.color,
    this.fontSize = 76,
    this.fontWeight = FontWeight.w300,
    this.letterSpacing = -1,
  });

  final String text;
  final Color color;
  final double fontSize;
  final FontWeight fontWeight;
  final double letterSpacing;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < text.length; i++)
          _DigitSlot(
            char: text[i],
            color: color,
            fontSize: fontSize,
            fontWeight: fontWeight,
            letterSpacing: letterSpacing,
            reduceMotion: reduceMotion,
          ),
      ],
    );
  }
}

class _DigitSlot extends StatelessWidget {
  const _DigitSlot({
    required this.char,
    required this.color,
    required this.fontSize,
    required this.fontWeight,
    required this.letterSpacing,
    required this.reduceMotion,
  });

  final String char;
  final Color color;
  final double fontSize;
  final FontWeight fontWeight;
  final double letterSpacing;
  final bool reduceMotion;

  bool get _isSeparator => char == ':';

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: 0.94,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final width = _isSeparator ? fontSize * 0.32 : fontSize * 0.6;

    return SizedBox(
      width: width,
      height: fontSize * 1.08,
      child: ClipRect(
        child: AnimatedSwitcher(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 300),
          switchInCurve: const Cubic(0.22, 1, 0.36, 1),
          switchOutCurve: const Cubic(0.55, 0, 0.75, 0),
          layoutBuilder: (currentChild, previousChildren) {
            return Stack(
              alignment: Alignment.center,
              children: [
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            );
          },
          transitionBuilder: (child, animation) {
            if (reduceMotion) return child;
            final incoming = child.key == ValueKey<String>(char);
            final begin = incoming
                ? const Offset(0, 0.48)
                : const Offset(0, -0.4);
            return ClipRect(
              child: FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: begin,
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
            );
          },
          child: Text(
            char,
            key: ValueKey<String>(char),
            style: style,
            textAlign: TextAlign.center,
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ),
    );
  }
}

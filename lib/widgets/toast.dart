import 'package:flutter/material.dart';

import '../theme/mode_palette.dart';

/// 全局提示条：深色/浅色自适应的小胶囊，显示时长由调用方控制
class ToastPill extends StatelessWidget {
  const ToastPill({super.key, required this.message, required this.palette});

  final String message;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.borderStrong, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: palette.isDark ? 0.4 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: palette.text,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/models.dart';

/// 一套配色：背景、文字、表面、强调色
@immutable
class Palette {
  const Palette({
    required this.background,
    required this.backgroundDeep,
    required this.text,
    required this.textDim,
    required this.textFaint,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.borderStrong,
    required this.track,
    required this.a1,
    required this.a2,
    required this.a3,
    required this.accent,
    required this.glow,
    required this.glowSoft,
    required this.blobAlpha1,
    required this.blobAlpha2,
    required this.blobAlpha3,
    required this.glassButton,
    required this.glassButtonActive,
    required this.glassButtonBorder,
    required this.isDark,
  });

  final Color background;
  final Color backgroundDeep;
  final Color text;
  final Color textDim;
  final Color textFaint;
  final Color surface;
  final Color surface2;
  final Color border;
  final Color borderStrong;
  final Color track;

  final Color a1;
  final Color a2;
  final Color a3;
  final Color accent;
  final Color glow;
  final Color glowSoft;

  final double blobAlpha1;
  final double blobAlpha2;
  final double blobAlpha3;

  final Color glassButton;
  final Color glassButtonActive;
  final Color glassButtonBorder;
  final bool isDark;

  List<Color> get gradientColors => [a1, a2, a3];

  /// 背景光晕：直接跟当前阶段的强调色走
  List<Color> get blobs => [
    a1.withValues(alpha: blobAlpha1),
    a2.withValues(alpha: blobAlpha2),
    a3.withValues(alpha: blobAlpha3),
  ];
}

/// 六个组合：两套主题 × 三个阶段
class ModePalette {
  const ModePalette._();

  static const Color _neonBg = Color(0xFF08080E);
  static const Color _neonBgDeep = Color(0xFF05050A);
  static const Color _neonText = Color(0xFFF4F4F8);
  static const Color _neonSurface = Color(0x0BFFFFFF);
  static const Color _neonSurface2 = Color(0x13FFFFFF);
  static const Color _neonBorder = Color(0x16FFFFFF);
  static const Color _neonBorderStrong = Color(0x29FFFFFF);
  static const Color _neonTrack = Color(0x0FFFFFFF);

  static const Color _morandiBg = Color(0xFFF5F0E9);
  static const Color _morandiBgDeep = Color(0xFFECE4D8);
  static const Color _morandiText = Color(0xFF2F2A26);
  static const Color _morandiSurface = Color(0x80FFFFFF);
  static const Color _morandiSurface2 = Color(0xB8FFFFFF);
  static const Color _morandiBorder = Color(0x172F2A26);
  static const Color _morandiBorderStrong = Color(0x292F2A26);
  static const Color _morandiTrack = Color(0x142F2A26);

  static Palette of(AppThemeMode theme, TimerMode mode) {
    final isNeon = theme == AppThemeMode.neon;

    final (Color a1, Color a2, Color a3, Color accent, double glowAlpha) =
        switch (mode) {
          TimerMode.focus => isNeon
              ? (
                  const Color(0xFF6D5EFC),
                  const Color(0xFF22D3EE),
                  const Color(0xFFFF5F9E),
                  const Color(0xFF8B7BFF),
                  0.55,
                )
              : (
                  const Color(0xFF8D9BB5),
                  const Color(0xFFA8B5A2),
                  const Color(0xFFC9A0A8),
                  const Color(0xFF8D9BB5),
                  0.45,
                ),
          TimerMode.shortBreak => isNeon
              ? (
                  const Color(0xFF34D399),
                  const Color(0xFF22D3EE),
                  const Color(0xFFA7F3D0),
                  const Color(0xFF4ADE9F),
                  0.5,
                )
              : (
                  const Color(0xFF9DB8A8),
                  const Color(0xFFB7C9C2),
                  const Color(0xFFCFE0D4),
                  const Color(0xFF9DB8A8),
                  0.45,
                ),
          TimerMode.longBreak => isNeon
              ? (
                  const Color(0xFFFBBF24),
                  const Color(0xFFFB7185),
                  const Color(0xFFFDA4AF),
                  const Color(0xFFFBBF24),
                  0.5,
                )
              : (
                  const Color(0xFFD9B382),
                  const Color(0xFFE0C3A0),
                  const Color(0xFFEFD9BB),
                  const Color(0xFFD9B382),
                  0.45,
                ),
        };

    return Palette(
      background: isNeon ? _neonBg : _morandiBg,
      backgroundDeep: isNeon ? _neonBgDeep : _morandiBgDeep,
      text: isNeon ? _neonText : _morandiText,
      textDim: isNeon
          ? _neonText.withValues(alpha: 0.58)
          : _morandiText.withValues(alpha: 0.6),
      textFaint: isNeon
          ? _neonText.withValues(alpha: 0.3)
          : _morandiText.withValues(alpha: 0.34),
      surface: isNeon ? _neonSurface : _morandiSurface,
      surface2: isNeon ? _neonSurface2 : _morandiSurface2,
      border: isNeon ? _neonBorder : _morandiBorder,
      borderStrong: isNeon ? _neonBorderStrong : _morandiBorderStrong,
      track: isNeon ? _neonTrack : _morandiTrack,
      a1: a1,
      a2: a2,
      a3: a3,
      accent: accent,
      glow: accent.withValues(alpha: glowAlpha),
      glowSoft: accent.withValues(alpha: glowAlpha * 0.5),
      blobAlpha1: isNeon ? 0.22 : 0.30,
      blobAlpha2: isNeon ? 0.15 : 0.24,
      blobAlpha3: isNeon ? 0.13 : 0.24,
      glassButton: isNeon
          ? const Color(0xFF0A0A12).withValues(alpha: 0.58)
          : const Color(0xFFFFFDF9).withValues(alpha: 0.82),
      glassButtonActive: isNeon
          ? const Color(0xFF161622).withValues(alpha: 0.78)
          : const Color(0xFFFFFDF9).withValues(alpha: 0.96),
      glassButtonBorder: isNeon
          ? const Color(0x26FFFFFF)
          : _morandiText.withValues(alpha: 0.14),
      isDark: isNeon,
    );
  }
}

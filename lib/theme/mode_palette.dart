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

/// 一套主题的基础色，与阶段无关
@immutable
class _ThemeBase {
  const _ThemeBase({
    required this.background,
    required this.backgroundDeep,
    required this.text,
    required this.textDimAlpha,
    required this.textFaintAlpha,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.borderStrong,
    required this.track,
    required this.blobAlpha1,
    required this.blobAlpha2,
    required this.blobAlpha3,
    required this.glassButton,
    required this.glassButtonAlpha,
    required this.glassButtonActive,
    required this.glassButtonActiveAlpha,
    required this.glassButtonBorder,
    required this.isDark,
  });

  final Color background;
  final Color backgroundDeep;
  final Color text;
  final double textDimAlpha;
  final double textFaintAlpha;
  final Color surface;
  final Color surface2;
  final Color border;
  final Color borderStrong;
  final Color track;
  final double blobAlpha1;
  final double blobAlpha2;
  final double blobAlpha3;
  final Color glassButton;
  final double glassButtonAlpha;
  final Color glassButtonActive;
  final double glassButtonActiveAlpha;
  final Color glassButtonBorder;
  final bool isDark;
}

/// 九种组合：三套主题 × 三个阶段
class ModePalette {
  const ModePalette._();

  static const _ThemeBase _neon = _ThemeBase(
    background: Color(0xFF08080E),
    backgroundDeep: Color(0xFF05050A),
    text: Color(0xFFF4F4F8),
    textDimAlpha: 0.58,
    textFaintAlpha: 0.3,
    surface: Color(0x0BFFFFFF),
    surface2: Color(0x13FFFFFF),
    border: Color(0x16FFFFFF),
    borderStrong: Color(0x29FFFFFF),
    track: Color(0x0FFFFFFF),
    blobAlpha1: 0.22,
    blobAlpha2: 0.15,
    blobAlpha3: 0.13,
    glassButton: Color(0xFF0A0A12),
    glassButtonAlpha: 0.58,
    glassButtonActive: Color(0xFF161622),
    glassButtonActiveAlpha: 0.78,
    glassButtonBorder: Color(0x26FFFFFF),
    isDark: true,
  );

  static final _ThemeBase _morandi = _ThemeBase(
    background: const Color(0xFFF5F0E9),
    backgroundDeep: const Color(0xFFECE4D8),
    text: const Color(0xFF2F2A26),
    textDimAlpha: 0.6,
    textFaintAlpha: 0.34,
    surface: const Color(0x80FFFFFF),
    surface2: const Color(0xB8FFFFFF),
    border: const Color(0x172F2A26),
    borderStrong: const Color(0x292F2A26),
    track: const Color(0x142F2A26),
    blobAlpha1: 0.3,
    blobAlpha2: 0.24,
    blobAlpha3: 0.24,
    glassButton: const Color(0xFFFFFDF9),
    glassButtonAlpha: 0.82,
    glassButtonActive: const Color(0xFFFFFDF9),
    glassButtonActiveAlpha: 0.96,
    glassButtonBorder: const Color(0xFF2F2A26).withValues(alpha: 0.14),
    isDark: false,
  );

  /// 樱花粉：米白粉底，比莫兰迪更暖、更偏玫瑰色相
  static final _ThemeBase _sakura = _ThemeBase(
    background: const Color(0xFFFBF3F4),
    backgroundDeep: const Color(0xFFF4E7EB),
    text: const Color(0xFF3A2B2F),
    textDimAlpha: 0.56,
    textFaintAlpha: 0.32,
    surface: const Color(0x80FFFFFF),
    surface2: const Color(0xB8FFFFFF),
    border: const Color(0x173A2B2F),
    borderStrong: const Color(0x293A2B2F),
    track: const Color(0x143A2B2F),
    blobAlpha1: 0.3,
    blobAlpha2: 0.24,
    blobAlpha3: 0.24,
    glassButton: const Color(0xFFFFFBFB),
    glassButtonAlpha: 0.82,
    glassButtonActive: const Color(0xFFFFFBFB),
    glassButtonActiveAlpha: 0.96,
    glassButtonBorder: const Color(0xFF3A2B2F).withValues(alpha: 0.14),
    isDark: false,
  );

  static _ThemeBase _baseOf(AppThemeMode theme) => switch (theme) {
    AppThemeMode.neon => _neon,
    AppThemeMode.morandi => _morandi,
    AppThemeMode.sakura => _sakura,
  };

  /// 每个主题 × 阶段的三色渐变、强调色与光晕强度
  static (Color, Color, Color, Color, double) _accentsOf(
    AppThemeMode theme,
    TimerMode mode,
  ) {
    return switch (theme) {
      AppThemeMode.neon => switch (mode) {
        TimerMode.focus => (
          const Color(0xFF6D5EFC),
          const Color(0xFF22D3EE),
          const Color(0xFFFF5F9E),
          const Color(0xFF8B7BFF),
          0.55,
        ),
        TimerMode.shortBreak => (
          const Color(0xFF34D399),
          const Color(0xFF22D3EE),
          const Color(0xFFA7F3D0),
          const Color(0xFF4ADE9F),
          0.5,
        ),
        TimerMode.longBreak => (
          const Color(0xFFFBBF24),
          const Color(0xFFFB7185),
          const Color(0xFFFDA4AF),
          const Color(0xFFFBBF24),
          0.5,
        ),
      },
      AppThemeMode.morandi => switch (mode) {
        TimerMode.focus => (
          const Color(0xFF8D9BB5),
          const Color(0xFFA8B5A2),
          const Color(0xFFC9A0A8),
          const Color(0xFF8D9BB5),
          0.45,
        ),
        TimerMode.shortBreak => (
          const Color(0xFF9DB8A8),
          const Color(0xFFB7C9C2),
          const Color(0xFFCFE0D4),
          const Color(0xFF9DB8A8),
          0.45,
        ),
        TimerMode.longBreak => (
          const Color(0xFFD9B382),
          const Color(0xFFE0C3A0),
          const Color(0xFFEFD9BB),
          const Color(0xFFD9B382),
          0.45,
        ),
      },
      AppThemeMode.sakura => switch (mode) {
        TimerMode.focus => (
          const Color(0xFFD98BA6),
          const Color(0xFFB8A6D9),
          const Color(0xFFE8B4C8),
          const Color(0xFFC98BA8),
          0.45,
        ),
        TimerMode.shortBreak => (
          const Color(0xFF9FCBB5),
          const Color(0xFFA9C6D9),
          const Color(0xFFC3D9C0),
          const Color(0xFF8FBFAC),
          0.45,
        ),
        TimerMode.longBreak => (
          const Color(0xFFE5B48C),
          const Color(0xFFF0C9A8),
          const Color(0xFFE8B6B6),
          const Color(0xFFDDA57F),
          0.45,
        ),
      },
    };
  }

  static Palette of(AppThemeMode theme, TimerMode mode) {
    final base = _baseOf(theme);
    final (a1, a2, a3, accent, glowAlpha) = _accentsOf(theme, mode);

    return Palette(
      background: base.background,
      backgroundDeep: base.backgroundDeep,
      text: base.text,
      textDim: base.text.withValues(alpha: base.textDimAlpha),
      textFaint: base.text.withValues(alpha: base.textFaintAlpha),
      surface: base.surface,
      surface2: base.surface2,
      border: base.border,
      borderStrong: base.borderStrong,
      track: base.track,
      a1: a1,
      a2: a2,
      a3: a3,
      accent: accent,
      glow: accent.withValues(alpha: glowAlpha),
      glowSoft: accent.withValues(alpha: glowAlpha * 0.5),
      blobAlpha1: base.blobAlpha1,
      blobAlpha2: base.blobAlpha2,
      blobAlpha3: base.blobAlpha3,
      glassButton: base.glassButton.withValues(alpha: base.glassButtonAlpha),
      glassButtonActive: base.glassButtonActive.withValues(
        alpha: base.glassButtonActiveAlpha,
      ),
      glassButtonBorder: base.glassButtonBorder,
      isDark: base.isDark,
    );
  }
}

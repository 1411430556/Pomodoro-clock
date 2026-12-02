import 'package:flutter/material.dart';

import '../models/models.dart';
import 'mode_palette.dart';

/// 半径与间距常量，和原 Web 版保持一致
class AppMetrics {
  const AppMetrics._();

  static const double radiusLg = 26;
  static const double radiusMd = 18;
  static const double radiusSm = 12;
  static const double navHeight = 64;

  static const Duration fast = Duration(milliseconds: 240);
  static const Duration easeOut = Duration(milliseconds: 320);
  static const Curve easeOutCurve = Cubic(0.22, 1, 0.36, 1);
  static const Curve springCurve = Cubic(0.34, 1.56, 0.64, 1);
}

/// 通过 InheritedWidget 把当前配色下发到整棵子树
class PaletteScope extends InheritedWidget {
  const PaletteScope({
    super.key,
    required this.palette,
    required this.mode,
    required this.themeMode,
    required super.child,
  });

  final Palette palette;
  final TimerMode mode;
  final AppThemeMode themeMode;

  static PaletteScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<PaletteScope>();
    assert(scope != null, 'PaletteScope not found in widget tree');
    return scope!;
  }

  @override
  bool updateShouldNotify(PaletteScope oldWidget) =>
      palette != oldWidget.palette ||
      mode != oldWidget.mode ||
      themeMode != oldWidget.themeMode;
}

/// 把 Flutter 的 ThemeData 与配色绑定，供 Material 组件使用
class AppTheme {
  const AppTheme._();

  static ThemeData build(Palette palette) {
    final brightness = palette.isDark ? Brightness.dark : Brightness.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: palette.accent,
      brightness: brightness,
      surface: palette.background,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      textTheme: TextTheme(
        bodyMedium: TextStyle(color: palette.text),
        bodySmall: TextStyle(color: palette.textDim),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
    );
  }
}

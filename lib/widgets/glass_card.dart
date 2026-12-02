import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 玻璃质感卡片容器
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius,
    this.onTap,
    this.highlight = false,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? radius;
  final VoidCallback? onTap;
  final bool highlight;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final palette = PaletteScope.of(context).palette;
    final r = radius ?? AppMetrics.radiusLg;

    final decoration = BoxDecoration(
      color: highlight ? palette.surface2 : palette.surface,
      borderRadius: BorderRadius.circular(r),
      border: Border.all(
        color: highlight ? palette.borderStrong : palette.border,
        width: 1,
      ),
    );

    final content = Padding(padding: padding, child: child);

    return Container(
      margin: margin,
      decoration: decoration,
      child: onTap == null
          ? content
          : Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(r),
                onTap: onTap,
                child: content,
              ),
            ),
    );
  }
}

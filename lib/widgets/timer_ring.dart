import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/mode_palette.dart';

/// 环形进度条
///
/// 由五层构成：
/// 1. 外层呼吸光晕
/// 2. 轨道圆
/// 3. 内侧刻度点
/// 4. 渐变进度弧 + 末端亮点
/// 5. 运行时沿弧滑动的流光
class TimerRing extends StatefulWidget {
  const TimerRing({
    super.key,
    required this.progress,
    required this.palette,
    required this.running,
    this.size = 300,
    this.stroke = 9,
    this.child,
  });

  final double progress;
  final Palette palette;
  final bool running;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  State<TimerRing> createState() => _TimerRingState();
}

class _TimerRingState extends State<TimerRing>
    with TickerProviderStateMixin {
  late final AnimationController _breath;
  late final AnimationController _sheen;

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat(reverse: true);
    _sheen = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();
  }

  @override
  void dispose() {
    _breath.dispose();
    _sheen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 呼吸光晕
          AnimatedBuilder(
            animation: _breath,
            builder: (context, _) {
              final t = reduceMotion ? 0.5 : _breath.value;
              final opacity = 0.42 + t * 0.4;
              final scale = 1 + t * 0.07;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: widget.size * 0.82,
                  height: widget.size * 0.82,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: palette.glow.withValues(alpha: opacity * 0.5),
                        blurRadius: 64,
                        spreadRadius: 12,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: Listenable.merge([_sheen, _breath]),
            builder: (context, _) {
              return CustomPaint(
                size: Size.square(widget.size),
                painter: _RingPainter(
                  progress: widget.progress.clamp(0.0, 1.0),
                  palette: palette,
                  stroke: widget.stroke,
                  sheenPhase: widget.running && !reduceMotion
                      ? _sheen.value
                      : -1,
                  breath: reduceMotion ? 0.5 : _breath.value,
                ),
              );
            },
          ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.palette,
    required this.stroke,
    required this.sheenPhase,
    required this.breath,
  });

  final double progress;
  final Palette palette;
  final double stroke;
  final double sheenPhase;
  final double breath;

  static const double _startAngle = -math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2 - 6;

    // 轨道
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = palette.track;
    canvas.drawCircle(center, radius, trackPaint);

    // 内侧刻度点
    final tickPaint = Paint()..color = palette.borderStrong;
    const tickCount = 60;
    for (var i = 0; i < tickCount; i++) {
      final angle = _startAngle + (i / tickCount) * 2 * math.pi;
      final tickRadius = radius - 22;
      final point = Offset(
        center.dx + math.cos(angle) * tickRadius,
        center.dy + math.sin(angle) * tickRadius,
      );
      canvas.drawCircle(point, 0.9, tickPaint);
    }

    if (progress <= 0.0005) {
      _paintSheen(canvas, center, radius);
      return;
    }

    // 进度弧
    final sweep = 2 * math.pi * progress;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: _startAngle,
        endAngle: _startAngle + 2 * math.pi,
        colors: [palette.a1, palette.a2, palette.a3, palette.a1],
        transform: const GradientRotation(0),
      ).createShader(rect)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    canvas.drawArc(rect, _startAngle, sweep, false, arcPaint);

    // 末端亮点
    if (progress > 0.004 && progress < 0.999) {
      final endAngle = _startAngle + sweep;
      final endPoint = Offset(
        center.dx + math.cos(endAngle) * radius,
        center.dy + math.sin(endAngle) * radius,
      );
      final dotGlow = Paint()
        ..color = palette.accent.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawCircle(endPoint, 7, dotGlow);
      canvas.drawCircle(
        endPoint,
        4,
        Paint()..color = Colors.white.withValues(alpha: 0.95),
      );
    }

    _paintSheen(canvas, center, radius);
  }

  void _paintSheen(Canvas canvas, Offset center, double radius) {
    if (sheenPhase < 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    const bandLength = 2 * math.pi * 0.13;
    final start = _startAngle + sheenPhase * 2 * math.pi;

    final sheenPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.9
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    canvas.drawArc(rect, start, bandLength, false, sheenPaint);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.sheenPhase != sheenPhase ||
      oldDelegate.palette != palette ||
      oldDelegate.breath != breath;
}

/// 读取当前配色的便捷包装
Palette usePalette(BuildContext context) => PaletteScope.of(context).palette;
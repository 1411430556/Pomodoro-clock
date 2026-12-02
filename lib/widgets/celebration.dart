import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/mode_palette.dart';

/// 专注完成时的庆祝动效
///
/// 三层扩散波纹 + 沿环形轨迹飞散的粒子。只在专注阶段完成时触发，
/// 配色固定为专注配色，避免阶段切换后颜色跳变。
class Celebration extends StatefulWidget {
  /// 由外部递增触发
  const Celebration({super.key, required this.trigger, required this.palette});

  /// 触发计数，变化时播放一次
  final int trigger;
  final Palette palette;

  @override
  State<Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<Celebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _lastTrigger = 0;

  static const int particleCount = 16;
  static const double startRadius = 126;

  @override
  void initState() {
    super.initState();
    _lastTrigger = widget.trigger;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didUpdateWidget(Celebration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != _lastTrigger) {
      _lastTrigger = widget.trigger;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return const SizedBox.shrink();

    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            if (!_controller.isAnimating && _controller.value == 0) {
              return const SizedBox.shrink();
            }
            return CustomPaint(
              painter: _CelebrationPainter(
                t: _controller.value,
                palette: widget.palette,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _CelebrationPainter extends CustomPainter {
  _CelebrationPainter({required this.t, required this.palette});

  final double t;
  final Palette palette;

  static const double _startRadius = _CelebrationState.startRadius;
  static const int _particles = _CelebrationState.particleCount;

  double _angleOf(int i) =>
      (360 / _particles) * i + ((i * 37) % 21) - 10;

  double _distanceOf(int i) => 74 + (i % 5) * 22 + ((i * 13) % 19);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;

    final center = size.center(Offset.zero);

    // 三圈波纹
    for (var ring = 0; ring < 3; ring++) {
      final local = ((t - ring * 0.13) / 1.2).clamp(0.0, 1.0);
      if (local <= 0 || local >= 1) continue;

      final eased = Curves.easeOutCubic.transform(local);
      final scale = 0.86 + eased * (1.72 - 0.86);
      final opacity = (1 - eased) * 0.9;
      if (opacity <= 0.01) continue;

      final radius = _startRadius * scale;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = palette.accent.withValues(alpha: opacity * 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(center, radius, paint);

      final corePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = palette.accent.withValues(alpha: opacity);
      canvas.drawCircle(center, radius, corePaint);
    }

    // 粒子
    final colors = [palette.a1, palette.a2, palette.a3];
    for (var i = 0; i < _particles; i++) {
      final delay = 0.02 * i;
      final local = ((t - delay) / 1.05).clamp(0.0, 1.0);
      if (local <= 0 || local >= 1) continue;

      final eased = Curves.easeOutQuart.transform(local);
      final angle = _angleOf(i) * math.pi / 180;
      final distance = _distanceOf(i);
      final radius = _startRadius + distance * eased;

      final position = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );

      // 透明度：先亮后灭
      final opacity = local < 0.18
          ? local / 0.18 * 0.95
          : (1 - (local - 0.18) / 0.82) * 0.95;
      if (opacity <= 0.01) continue;

      final dotSize = (6 - (i % 3)) * (1 - eased * 0.7);
      final paint = Paint()
        ..color = colors[i % 3].withValues(alpha: opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      canvas.drawCircle(position, math.max(1.2, dotSize), paint);
    }
  }

  @override
  bool shouldRepaint(_CelebrationPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.palette != palette;
}

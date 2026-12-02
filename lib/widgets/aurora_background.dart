import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/mode_palette.dart';

/// 极光背景：三层缓慢漂移的模糊光斑 + 噪点纹理。
///
/// 相比原 Web 版的三层 CSS blur，这里用两层 `ImageFiltered` 光斑
/// 加一层静态噪点，兼顾观感与低端机 GPU 压力。
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({
    super.key,
    required this.palette,
    required this.child,
  });

  final Palette palette;
  final Widget child;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Stack(
      children: [
        // Stack 默认 StackFit.loose，无子节点的 ColoredBox 会被压成 0×0，
        // 必须用 Positioned.fill 才能铺满整个背景
        Positioned.fill(child: ColoredBox(color: palette.background)),
        if (!reduceMotion)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              painter: _AuroraPainter(
                palette: palette,
                phase: _controller.value,
              ),
              size: Size.infinite,
            ),
          )
        else
          CustomPaint(
            painter: _AuroraPainter(palette: palette, phase: 0.25),
            size: Size.infinite,
          ),
        const Positioned.fill(
          child: IgnorePointer(child: _GrainOverlay()),
        ),
        widget.child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({required this.palette, required this.phase});

  final Palette palette;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final blobs = palette.blobs;
    final centers = [
      Offset(size.width * 0.22, size.height * 0.18),
      Offset(size.width * 0.82, size.height * 0.34),
      Offset(size.width * 0.48, size.height * 0.86),
    ];
    final radius = size.shortestSide * 0.72;

    // 三个光斑各自的漂移周期与相位，避免同步移动显得机械
    const speeds = [1.0, 0.74, 1.26];
    const phaseOffsets = [0.0, 0.42, 0.78];

    for (var i = 0; i < 3; i++) {
      final angle = (phase * speeds[i] + phaseOffsets[i]) * 2 * math.pi;
      final drift = Offset(
        math.cos(angle) * size.width * 0.12,
        math.sin(angle * 1.3) * size.height * 0.08,
      );

      final paint = Paint()
        ..color = blobs[i]
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 96);

      canvas.drawCircle(centers[i] + drift, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.palette != palette;
}

/// 静态噪点，用 shader 一次绘制，不做逐像素计算
class _GrainOverlay extends StatelessWidget {
  const _GrainOverlay();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GrainPainter(), size: Size.infinite);
  }
}

class _GrainPainter extends CustomPainter {
  static ui.Image? _cached;
  static const int _tile = 96;

  @override
  void paint(Canvas canvas, Size size) {
    _cached ??= _buildNoiseTile();
    final image = _cached;
    if (image == null) return;

    final paint = Paint()..filterQuality = FilterQuality.none;
    final shader = ImageShader(
      image,
      TileMode.repeated,
      TileMode.repeated,
      Matrix4.identity().storage,
    );
    paint.shader = shader;
    paint.color = const Color(0x08FFFFFF);
    canvas.drawRect(Offset.zero & size, paint);
  }

  /// 生成一张 96×96 的半透明噪点贴图
  static ui.Image? _buildNoiseTile() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final random = math.Random(7);

    for (var y = 0; y < _tile; y++) {
      for (var x = 0; x < _tile; x++) {
        final value = random.nextInt(255);
        if (value % 3 != 0) continue;
        final paint = Paint()
          ..color = Color.fromARGB(
            14 + (value % 22),
            255,
            255,
            255,
          );
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
          paint,
        );
      }
    }

    final picture = recorder.endRecording();
    return picture.toImageSync(_tile, _tile);
  }

  @override
  bool shouldRepaint(_GrainPainter oldDelegate) => false;
}

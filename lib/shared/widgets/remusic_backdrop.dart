import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// A quiet ambient field for ReMusic surfaces: paper/booth ground, a soft
/// corner wash, slowly twisting lines and a small dot grid. Motion is one
/// authored, low-amplitude loop; Reduce Motion leaves the composition intact.
class ReMusicBackdrop extends StatefulWidget {
  const ReMusicBackdrop({super.key, this.intensity = 1.0});

  final double intensity;

  @override
  State<ReMusicBackdrop> createState() => _ReMusicBackdropState();
}

class _ReMusicBackdropState extends State<ReMusicBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (reduce) {
        _controller.stop();
        _controller.value = 0.22;
      } else {
        _controller.repeat();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accent(context);
    final ink = AppColors.ink(context);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _BackdropPainter(
            t: _controller.value,
            dark: isDark,
            accent: accent.withValues(alpha: 0.11 * widget.intensity),
            ink: ink.withValues(alpha: (isDark ? 0.055 : 0.045) * widget.intensity),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  final double t;
  final bool dark;
  final Color accent;
  final Color ink;

  const _BackdropPainter({
    required this.t,
    required this.dark,
    required this.accent,
    required this.ink,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final base = dark ? AppColorsDark.bg : AppColorsLight.bg;
    final washColor = dark ? AppColorsDark.accent : AppColorsLight.accent;
    final gradient = RadialGradient(
      center: const Alignment(0.75, -0.85),
      radius: 1.05,
      colors: [
        washColor.withValues(alpha: dark ? 0.16 : 0.10),
        base.withValues(alpha: 0),
      ],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = ink;
    for (var layer = 0; layer < 4; layer++) {
      final path = Path();
      final phase = t * math.pi * 2 + layer * 0.7;
      for (var i = 0; i <= 60; i++) {
        final u = i / 60;
        final x = size.width * (-0.08 + u * 1.16);
        final y = size.height *
            (0.12 + layer * 0.035) +
            math.sin(u * math.pi * 2.2 + phase) *
                size.height *
                0.045 *
                math.sin(u * math.pi);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, stroke..color = ink.withValues(alpha: ink.a * (1 - layer * 0.12)));
    }

    final dot = Paint()..color = accent;
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        final offset = Offset(
          size.width * 0.09 + col * 9,
          size.height - 72 + row * 9,
        );
        canvas.drawCircle(offset, 1.7, dot);
      }
    }

    // A soft paper/booth vignette at the bottom edge.
    final vignette = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        base.withValues(alpha: 0),
        base.withValues(alpha: 0.72),
      ],
    );
    canvas.drawRect(
      Rect.fromLTRB(0, size.height * 0.66, size.width, size.height),
      Paint()..shader = vignette.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) =>
      old.t != t || old.dark != dark || old.accent != accent || old.ink != ink;
}

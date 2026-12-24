import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// The ReMusic listening field: paper/booth ground, a soft corner wash, three
/// slow memory lines, a small dot grid and a bottom vignette.
///
/// The lines are the product's signature motion, so they are back. They are
/// deliberately lighter than the original four-line field: one clock at 26s,
/// three paths with fewer samples, and a painter that repaints from the
/// controller directly instead of rebuilding the widget tree each frame. The
/// static ground and vignette live in separate layers so only the strands pay
/// for a frame. Reduce Motion freezes the composition; a covered route stops
/// the ticker through Flutter's TickerMode.
class ReMusicBackdrop extends StatefulWidget {
  const ReMusicBackdrop({super.key});

  @override
  State<ReMusicBackdrop> createState() => _ReMusicBackdropState();
}

class _ReMusicBackdropState extends State<ReMusicBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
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
    if (reduce == _reduceMotion) return;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.stop();
      _controller.value = 0.18;
    } else {
      _controller.repeat();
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
    final ground = AppColors.bg(context);
    final wash = isDark ? AppColorsDark.accent : AppColorsLight.accent;

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: ground,
              gradient: RadialGradient(
                center: const Alignment(0.75, -0.85),
                radius: 1.05,
                colors: [
                  wash.withValues(alpha: isDark ? 0.16 : 0.10),
                  ground.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  ground.withValues(alpha: 0),
                  ground.withValues(alpha: 0.72),
                ],
                stops: const [0.66, 1.0],
              ),
            ),
          ),
          RepaintBoundary(
            child: CustomPaint(
              painter: _BackdropLinePainter(
                time: _controller,
                ink: ink.withValues(alpha: isDark ? 0.075 : 0.06),
                accent: accent.withValues(alpha: isDark ? 0.18 : 0.14),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}

class _BackdropLinePainter extends CustomPainter {
  _BackdropLinePainter({
    required this.time,
    required this.ink,
    required this.accent,
  }) : super(repaint: time);

  final Animation<double> time;
  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    // Three slow strands. Horizontal travel is gentle; the vertical swell is
    // bounded so the field never competes with the sleeve.
    for (var layer = 0; layer < 3; layer++) {
      final path = Path();
      final phase = t * math.pi * 2 + layer * 0.8;
      for (var i = 0; i <= 40; i++) {
        final u = i / 40;
        final x = size.width * (-0.08 + u * 1.16);
        final y = size.height * (0.14 + layer * 0.045) +
            math.sin(u * math.pi * 2.2 + phase) *
                size.height *
                0.035 *
                math.sin(u * math.pi);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      stroke.color = ink.withValues(alpha: ink.a * (1 - layer * 0.14));
      canvas.drawPath(path, stroke);
    }

    final dot = Paint()..color = accent;
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        canvas.drawCircle(
          Offset(
            size.width * 0.09 + col * 9,
            size.height - 72 + row * 9,
          ),
          1.7,
          dot,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropLinePainter old) =>
      old.ink != ink || old.accent != accent;
}

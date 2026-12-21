import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';

/// Two-series donut for the clear/keep outcome split. One accent hue and one
/// supporting hue, no 3D, no pies with eight slices.
class OutcomeDonut extends StatelessWidget {
  final int cleared;
  final int kept;
  final double size;
  final String centerTop;
  final String centerBottom;

  const OutcomeDonut({
    super.key,
    required this.cleared,
    required this.kept,
    this.size = 168,
    this.centerTop = '',
    this.centerBottom = 'decisions',
  });

  @override
  Widget build(BuildContext context) {
    final total = cleared + kept;
    final clearColor = AppColors.negative(context);
    final keepColor = AppColors.positive(context);
    final track = AppColors.surfaceAlt(context);
    final percent = total == 0 ? 0 : ((cleared / total) * 100).round();
    return Semantics(
      label: total == 0
          ? 'No decisions yet'
          : '$cleared cleared, $kept kept, $percent percent cleared',
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) => CustomPaint(
            painter: _DonutPainter(
              cleared: cleared,
              kept: kept,
              progress: t,
              clearColor: clearColor,
              keepColor: keepColor,
              track: track,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    centerTop.isEmpty ? (total == 0 ? '—' : '$percent%') : centerTop,
                    style: AppTextStyles.numeric(context, size: 30),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    centerBottom,
                    style: AppTextStyles.label_small(context).copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final int cleared;
  final int kept;
  final double progress;
  final Color clearColor;
  final Color keepColor;
  final Color track;

  const _DonutPainter({
    required this.cleared,
    required this.kept,
    required this.progress,
    required this.clearColor,
    required this.keepColor,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.13;
    final rect = Offset.zero & size;
    final inner = rect.deflate(stroke / 2 + 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(inner, -math.pi / 2, math.pi * 2, false, base);

    final total = cleared + kept;
    if (total == 0) return;
    final clearedSweep = math.pi * 2 * (cleared / total) * progress;
    final keptSweep = math.pi * 2 * (kept / total) * progress;

    final clearPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..color = clearColor;
    final keepPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..color = keepColor;

    if (clearedSweep > 0) {
      canvas.drawArc(inner, -math.pi / 2, clearedSweep, false, clearPaint);
    }
    if (keptSweep > 0) {
      canvas.drawArc(inner, -math.pi / 2 + clearedSweep, keptSweep, false, keepPaint);
    }

    // Hairline separators keep the two segments legible where they meet.
    for (final angle in [-math.pi / 2, -math.pi / 2 + clearedSweep]) {
      final cosA = math.cos(angle);
      final sinA = math.sin(angle);
      final radius = inner.width / 2;
      final center = inner.center;
      canvas.drawLine(
        center + Offset(cosA * (radius - stroke / 2), sinA * (radius - stroke / 2)),
        center + Offset(cosA * (radius + stroke / 2), sinA * (radius + stroke / 2)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55)
          ..strokeWidth = 1.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress ||
      old.cleared != cleared ||
      old.kept != kept ||
      old.clearColor != clearColor ||
      old.keepColor != keepColor;
}

/// Four-axis taste portrait. Every point is a 0..1 audio feature; the shape is
/// the weighted blend of the user's average and the current search weights.
class TasteRadarChart extends StatelessWidget {
  final double valence;
  final double energy;
  final double danceability;
  final double acousticness;
  final double size;

  const TasteRadarChart({
    super.key,
    required this.valence,
    required this.energy,
    required this.danceability,
    required this.acousticness,
    this.size = 210,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    return Semantics(
      label:
          'Taste portrait. Mood ${(valence * 100).round()} percent, energy ${(energy * 100).round()} percent, danceability ${(danceability * 100).round()} percent, acousticness ${(acousticness * 100).round()} percent.',
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) => CustomPaint(
            painter: _RadarPainter(
              values: [valence, energy, danceability, acousticness],
              progress: t,
              accent: accent,
              grid: AppColors.line(context),
              labelStyle: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.inkMuted(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<double> values;
  final double progress;
  final Color accent;
  final Color grid;
  final TextStyle labelStyle;

  const _RadarPainter({
    required this.values,
    required this.progress,
    required this.accent,
    required this.grid,
    required this.labelStyle,
  });

  static const labels = ['mood', 'energy', 'dance', 'acoustic'];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 2);
    final radius = math.min(size.width, size.height) * 0.31;
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = grid;

    for (var ring = 1; ring <= 4; ring++) {
      final r = radius * ring / 4;
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final angle = -math.pi / 2 + i * math.pi / 2;
        final p = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }
    for (var i = 0; i < 4; i++) {
      final angle = -math.pi / 2 + i * math.pi / 2;
      canvas.drawLine(center, center + Offset(math.cos(angle) * radius, math.sin(angle) * radius), gridPaint);
    }

    final path = Path();
    for (var i = 0; i < 4; i++) {
      final angle = -math.pi / 2 + i * math.pi / 2;
      final r = radius * values[i].clamp(0.0, 1.0) * progress;
      final p = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = accent.withValues(alpha: 0.18));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = accent,
    );
    for (var i = 0; i < 4; i++) {
      final angle = -math.pi / 2 + i * math.pi / 2;
      final r = radius * values[i].clamp(0.0, 1.0) * progress;
      final p = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
      canvas.drawCircle(p, 3.2, Paint()..color = accent);
    }

    for (var i = 0; i < 4; i++) {
      final angle = -math.pi / 2 + i * math.pi / 2;
      final p = center + Offset(math.cos(angle) * (radius + 18), math.sin(angle) * (radius + 14));
      final painter = TextPainter(
        text: TextSpan(text: labels[i], style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, p - Offset(painter.width / 2, painter.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) =>
      old.progress != progress ||
      old.values[0] != values[0] ||
      old.values[1] != values[1] ||
      old.values[2] != values[2] ||
      old.values[3] != values[3] ||
      old.accent != accent;
}

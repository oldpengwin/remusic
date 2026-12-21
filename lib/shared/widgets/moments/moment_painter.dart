import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../core/motion/ui_moment.dart';

/// Draws all 36 UI Moments glyphs. The painter is intentionally self-contained:
/// every glyph is vector, monochrome and driven by [progress] in 0..1.
class MomentPainter extends CustomPainter {
  final UiMoment moment;
  final double progress;
  final Color color;
  final bool active;

  const MomentPainter({
    required this.moment,
    required this.progress,
    required this.color,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.clamp(0.0, 1.0);
    final s = math.min(size.width, size.height);
    final c = Offset(size.width / 2, size.height / 2);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.055
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = color;
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.035
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 0.28);

    switch (moment) {
      case UiMoment.orbitPair:
        _orbitPair(canvas, s, c, stroke, fill, dim, t);
      case UiMoment.switchToggle:
        _switchToggle(canvas, s, c, stroke, fill, t);
      case UiMoment.like:
        _like(canvas, s, c, stroke, fill, t);
      case UiMoment.playPause:
        _playPause(canvas, s, c, stroke, fill, t);
      case UiMoment.checkbox:
        _checkbox(canvas, s, c, stroke, fill, t);
      case UiMoment.dashRing:
        _dashRing(canvas, s, c, stroke, fill, dim, t);
      case UiMoment.send:
        _send(canvas, s, c, stroke, fill, t);
      case UiMoment.segmented:
        _segmented(canvas, s, c, stroke, fill, t);
      case UiMoment.bookmark:
        _bookmark(canvas, s, c, stroke, fill, t);
      case UiMoment.search:
        _search(canvas, s, c, stroke, fill, t);
      case UiMoment.submit:
        _submit(canvas, s, c, stroke, fill, t);
      case UiMoment.menu:
        _menu(canvas, s, c, stroke, t);
      case UiMoment.copy:
        _copy(canvas, s, c, stroke, fill, t);
      case UiMoment.slider:
        _slider(canvas, s, c, stroke, fill, t);
      case UiMoment.darkMode:
        _darkMode(canvas, s, c, stroke, fill, t);
      case UiMoment.wireCube:
        _wireCube(canvas, s, c, stroke, t);
      case UiMoment.addToCart:
        _addToCart(canvas, s, c, stroke, fill, t);
      case UiMoment.follow:
        _follow(canvas, s, c, stroke, fill, t);
      case UiMoment.pendulum:
        _pendulum(canvas, s, c, stroke, fill, dim, t);
      case UiMoment.download:
        _download(canvas, s, c, stroke, fill, t);
      case UiMoment.twistLines:
        _twistLines(canvas, s, c, stroke, t);
      case UiMoment.favorite:
        _favorite(canvas, s, c, stroke, fill, t);
      case UiMoment.dotRing:
        _dotRing(canvas, s, c, fill, t);
      case UiMoment.mute:
        _mute(canvas, s, c, stroke, fill, t);
      case UiMoment.stepper:
        _stepper(canvas, s, c, stroke, fill, t);
      case UiMoment.pageDots:
        _pageDots(canvas, s, c, fill, t);
      case UiMoment.starTrace:
        _starTrace(canvas, s, c, stroke, fill, t);
      case UiMoment.notify:
        _notify(canvas, s, c, stroke, fill, t);
      case UiMoment.refresh:
        _refresh(canvas, s, c, stroke, t);
      case UiMoment.lock:
        _lock(canvas, s, c, stroke, fill, t);
      case UiMoment.dotGrid:
        _dotGrid(canvas, s, c, fill, t);
      case UiMoment.add:
        _add(canvas, s, c, stroke, fill, t);
      case UiMoment.constellation:
        _constellation(canvas, s, c, stroke, fill, t);
      case UiMoment.pin:
        _pin(canvas, s, c, stroke, fill, t);
      case UiMoment.thumbsUp:
        _thumbsUp(canvas, s, c, stroke, fill, t);
      case UiMoment.squareTrace:
        _squareTrace(canvas, s, c, stroke, fill, t);
    }
  }

  Offset _polar(Offset c, double r, double angle) =>
      c + Offset(math.cos(angle) * r, math.sin(angle) * r);

  double _ease(double t) => Curves.easeOutCubic.transform(t);

  // 01 Orbit Pair
  void _orbitPair(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, Paint dim, double t) {
    final r = s * 0.32;
    canvas.drawCircle(c, r, dim);
    final a = math.pi * 2 * t;
    final shrink = 1 - 0.45 * math.sin(math.pi * t).abs();
    final first = _polar(c, r, -math.pi / 2 + a * 0.5);
    final second = _polar(c, r, -math.pi / 2 - a * 0.5);
    canvas.drawCircle(first, s * 0.07 * shrink, fill);
    canvas.drawCircle(second, s * 0.07 * shrink, fill..color = color.withValues(alpha: 0.65));
  }

  // 02 Switch
  void _switchToggle(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final track = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: s * 0.72, height: s * 0.36),
      Radius.circular(s * 0.2),
    );
    canvas.drawRRect(track, Paint()..color = color.withValues(alpha: 0.08 + 0.08 * e));
    canvas.drawRRect(track, stroke);
    final knobX = lerpDouble(c.dx - s * 0.2, c.dx + s * 0.2, e)!;
    canvas.drawCircle(Offset(knobX, c.dy), s * 0.13, fill);
    canvas.drawCircle(
      Offset(knobX, c.dy),
      s * 0.18,
      Paint()..color = color.withValues(alpha: (1 - e) * 0.12),
    );
  }

  // 03 Like
  void _like(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
    final heart = _heartPath(Offset(c.dx - s * 0.08, c.dy), s * 0.22 * (0.8 + 0.2 * e));
    final burst = math.sin(math.pi * t).clamp(0.0, 1.0);
    final paint = Paint()..color = color.withValues(alpha: 0.25 + 0.75 * t);
    canvas.drawPath(heart, paint);
    if (burst > 0) {
      for (var i = 0; i < 6; i++) {
        final angle = -math.pi / 2 + i * math.pi / 3;
        final from = _polar(Offset(c.dx - s * 0.08, c.dy), s * 0.3, angle);
        final to = _polar(Offset(c.dx - s * 0.08, c.dy), s * (0.3 + 0.07 * burst), angle);
        canvas.drawLine(
          from,
          to,
          Paint()
            ..color = color.withValues(alpha: 0.4 * burst)
            ..strokeWidth = s * 0.025
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    _text(canvas, '129', Offset(c.dx + s * 0.3, c.dy), s * 0.15,
        color.withValues(alpha: 0.35 + 0.65 * t));
  }

  // 04 Play / Pause
  void _playPause(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    canvas.drawCircle(c, s * 0.34, stroke..color = color.withValues(alpha: 0.28));
    stroke.color = color;
    final playPath = Path()
      ..moveTo(c.dx - s * 0.07, c.dy - s * 0.14)
      ..lineTo(c.dx + s * 0.14, c.dy)
      ..lineTo(c.dx - s * 0.07, c.dy + s * 0.14)
      ..close();
    final playPaint = Paint()..color = color.withValues(alpha: 1 - e);
    canvas.drawPath(playPath, playPaint);

    final pausePaint = Paint()..color = color.withValues(alpha: e);
    final pauseRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: s * 0.34, height: s * 0.34),
      Radius.circular(s * 0.08),
    );
    canvas.save();
    canvas.clipRRect(pauseRect);
    canvas.drawRect(
      Rect.fromCenter(center: Offset(c.dx - s * 0.075, c.dy), width: s * 0.08, height: s * 0.26),
      pausePaint,
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(c.dx + s * 0.075, c.dy), width: s * 0.08, height: s * 0.26),
      pausePaint,
    );
    canvas.restore();
  }

  // 05 Checkbox
  void _checkbox(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: s * 0.56, height: s * 0.56),
      Radius.circular(s * 0.14),
    );
    canvas.drawRRect(box, Paint()..color = color.withValues(alpha: 0.12 * e));
    canvas.drawRRect(box, stroke);
    final check = Path()
      ..moveTo(c.dx - s * 0.15, c.dy + s * 0.01)
      ..lineTo(c.dx - s * 0.035, c.dy + s * 0.135)
      ..lineTo(c.dx + s * 0.17, c.dy - s * 0.13);
    _trace(canvas, check, e, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color);
  }

  // 06 Dash Ring
  void _dashRing(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, Paint dim, double t) {
    final r = s * 0.31;
    for (var i = 0; i < 12; i++) {
      final start = 2 * math.pi * i / 12 + 2 * math.pi * t * 0.18;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        start,
        0.16,
        false,
        dim,
      );
    }
    final sweepPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.075
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      math.pi * 1.65 * _ease(t),
      false,
      sweepPaint,
    );
    final end = _polar(c, r, -math.pi / 2 + math.pi * 1.65 * _ease(t));
    canvas.drawCircle(end, s * 0.04, fill);
  }

  // 07 Send
  void _send(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: s * 0.82, height: s * 0.38),
      Radius.circular(s * 0.22),
    );
    canvas.drawRRect(pill, stroke..color = color.withValues(alpha: 0.6 - 0.35 * e));
    stroke.color = color;
    final check = Path()
      ..moveTo(c.dx - s * 0.13, c.dy + s * 0.01)
      ..lineTo(c.dx - s * 0.025, c.dy + s * 0.12)
      ..lineTo(c.dx + s * 0.15, c.dy - s * 0.11);
    _trace(canvas, check, e, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 0.2 + 0.8 * e));
    final planeX = lerpDouble(c.dx + s * 0.26, c.dx + s * 0.52, e)!;
    final plane = Path()
      ..moveTo(planeX - s * 0.12, c.dy)
      ..lineTo(planeX + s * 0.14, c.dy - s * 0.13)
      ..lineTo(planeX + s * 0.05, c.dy + s * 0.14)
      ..lineTo(planeX, c.dy + s * 0.04)
      ..close();
    canvas.drawPath(plane, Paint()..color = color.withValues(alpha: (1 - e) * 0.8));
  }

  // 08 Segmented
  void _segmented(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final outer = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: s * 0.86, height: s * 0.38),
      Radius.circular(s * 0.14),
    );
    canvas.drawRRect(outer, stroke..color = color.withValues(alpha: 0.35));
    stroke.color = color;
    final selected = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(c.dx + (e - 0.5) * s * 0.38, c.dy),
        width: s * 0.42,
        height: s * 0.28,
      ),
      Radius.circular(s * 0.1),
    );
    canvas.drawRRect(selected, Paint()..color = color.withValues(alpha: 0.92));
    _text(canvas, 'List', Offset(c.dx - s * 0.2, c.dy), s * 0.13, color.withValues(alpha: 0.45));
    _text(canvas, 'Grid', Offset(c.dx + s * 0.2, c.dy), s * 0.13, color.withValues(alpha: 0.45));
    canvas.drawRRect(selected, Paint()..color = color.withValues(alpha: 0.2));
  }

  // 09 Bookmark
  void _bookmark(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final path = _bookmarkPath(c, s);
    canvas.drawPath(path, stroke..color = color.withValues(alpha: 0.6));
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, c.dy + s * 0.3 - s * 0.62 * e, s, s));
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.9));
    canvas.restore();
    stroke.color = color;
    canvas.drawPath(path, stroke..color = color.withValues(alpha: 0.5 + 0.5 * e));
  }

  // 10 Search
  void _search(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: s * 0.86, height: s * 0.38),
      Radius.circular(s * 0.22),
    );
    canvas.drawRRect(pill, stroke..color = color.withValues(alpha: 0.55));
    stroke.color = color;
    final lens = Offset(c.dx - s * 0.26 + e * s * 0.1, c.dy - s * 0.02);
    canvas.drawCircle(lens, s * 0.1, stroke);
    canvas.drawLine(lens + Offset(s * 0.07, s * 0.07), lens + Offset(s * 0.15, s * 0.15), stroke);
    _text(canvas, 'Search', Offset(c.dx + s * 0.1, c.dy), s * 0.13, color.withValues(alpha: 0.45));
  }

  // 11 Submit
  void _submit(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: s * 0.86, height: s * 0.38),
      Radius.circular(s * 0.2),
    );
    canvas.drawRRect(pill, Paint()..color = color.withValues(alpha: 0.08 + 0.12 * e));
    canvas.drawRRect(pill, stroke..color = color.withValues(alpha: 0.5));
    _text(canvas, 'Continue', c, s * 0.13, color.withValues(alpha: 1 - e));
    final check = Path()
      ..moveTo(c.dx - s * 0.14, c.dy + s * 0.02)
      ..lineTo(c.dx - s * 0.03, c.dy + s * 0.12)
      ..lineTo(c.dx + s * 0.16, c.dy - s * 0.11);
    _trace(canvas, check, e, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 0.2 + 0.8 * e));
  }

  // 12 Menu
  void _menu(Canvas canvas, double s, Offset c, Paint stroke, double t) {
    final e = _ease(t);
    final half = s * 0.26;
    final spread = s * 0.15;
    final top = Offset.lerp(Offset(-s * 0.06, -s * 0.15), Offset.zero, e)!;
    final bottom = Offset.lerp(Offset(s * 0.06, s * 0.15), Offset.zero, e)!;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    var p = stroke;
    p.color = color.withValues(alpha: 1 - e * 0.3);
    canvas.drawLine(Offset(-half, -spread) + top, Offset(half, -spread) + top, p);
    canvas.drawLine(Offset(-half + e * half, 0), Offset(half - e * half, 0), p..color = color.withValues(alpha: 1 - e));
    p.color = color;
    canvas.drawLine(Offset(-half, spread) + bottom, Offset(half, spread) + bottom, p);
    if (e > 0.01) {
      canvas.save();
      canvas.rotate(math.pi / 4 * e);
      canvas.drawLine(Offset(-half, 0), Offset(half, 0), p);
      canvas.rotate(-math.pi / 2 * e);
      canvas.drawLine(Offset(-half, 0), Offset(half, 0), p);
      canvas.restore();
    }
    canvas.restore();
  }

  // 13 Copy
  void _copy(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final back = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(c.dx - s * 0.11, c.dy - s * 0.1), width: s * 0.36, height: s * 0.42),
      Radius.circular(s * 0.08),
    );
    final front = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(c.dx + s * 0.1, c.dy + s * 0.1), width: s * 0.36, height: s * 0.42),
      Radius.circular(s * 0.08),
    );
    canvas.drawRRect(back, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawRRect(back, stroke..color = color.withValues(alpha: 0.35));
    canvas.drawRRect(front, Paint()..color = color.withValues(alpha: 0.16 + 0.08 * e));
    canvas.drawRRect(front, stroke..color = color.withValues(alpha: 0.8));
    final check = Path()
      ..moveTo(c.dx - s * 0.01, c.dy + s * 0.11)
      ..lineTo(c.dx + s * 0.055, c.dy + s * 0.18)
      ..lineTo(c.dx + s * 0.16, c.dy + s * 0.06);
    _trace(canvas, check, e, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.045
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 0.2 + 0.8 * e));
  }

  // 14 Slider
  void _slider(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final left = c.dx - s * 0.35;
    final right = c.dx + s * 0.35;
    canvas.drawLine(Offset(left, c.dy), Offset(right, c.dy), stroke..color = color.withValues(alpha: 0.3));
    stroke.color = color;
    final knob = Offset(lerpDouble(left + s * 0.04, right - s * 0.04, e)!, c.dy);
    canvas.drawLine(Offset(left, c.dy), knob, stroke..color = color.withValues(alpha: 0.95));
    canvas.drawCircle(Offset(knob.dx, c.dy + s * 0.035), s * 0.09, Paint()..color = color.withValues(alpha: 0.14));
    canvas.drawCircle(knob, s * 0.08, fill);
  }

  // 15 Dark Mode
  void _darkMode(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final from = _polar(c, s * 0.29, angle);
      final to = _polar(c, s * 0.38, angle);
      canvas.drawLine(
        from,
        to,
        Paint()
          ..color = color.withValues(alpha: (1 - e) * 0.5)
          ..strokeWidth = s * 0.035
          ..strokeCap = StrokeCap.round,
      );
    }
    final sun = Path()..addOval(Rect.fromCircle(center: c, radius: s * 0.23));
    final cut = Path()
      ..addOval(Rect.fromCircle(
        center: c + Offset(s * 0.15 * e, -s * 0.05 * e),
        radius: s * 0.22,
      ));
    canvas.drawPath(Path.combine(PathOperation.difference, sun, cut), Paint()..color = color);
    for (var i = 0; i < 3; i++) {
      final star = Offset(c.dx + s * (0.2 + i * 0.06), c.dy - s * (0.23 - i * 0.07));
      canvas.drawCircle(star, s * 0.02 * e, Paint()..color = color.withValues(alpha: 0.8 * e));
    }
  }

  // 16 Wire Cube
  void _wireCube(Canvas canvas, double s, Offset c, Paint stroke, double t) {
    final a = t * math.pi * 2;
    final vertices = <Offset>[];
    for (final x in [-1, 1]) {
      for (final y in [-1, 1]) {
        for (final z in [-1, 1]) {
          final rx = x * math.cos(a) - z * math.sin(a);
          final rz = x * math.sin(a) + z * math.cos(a);
          vertices.add(c + Offset(rx * s * 0.22, y * s * 0.22 - rz * s * 0.12));
        }
      }
    }
    // index = (x+1)/2 * 4 + (y+1)/2 * 2 + (z+1)/2
    final edges = [
      [0, 1], [0, 2], [0, 4], [1, 3], [1, 5], [2, 3],
      [2, 6], [3, 7], [4, 5], [4, 6], [5, 7], [6, 7],
    ];
    for (final edge in edges) {
      canvas.drawLine(vertices[edge[0]], vertices[edge[1]], stroke..color = color.withValues(alpha: 0.55));
    }
    stroke.color = color;
  }

  // 17 Add to Cart
  void _addToCart(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final basket = Path()
      ..moveTo(c.dx - s * 0.27, c.dy - s * 0.2)
      ..lineTo(c.dx - s * 0.2, c.dy + s * 0.28)
      ..lineTo(c.dx + s * 0.2, c.dy + s * 0.28)
      ..lineTo(c.dx + s * 0.27, c.dy - s * 0.2);
    canvas.drawPath(basket, stroke..color = color.withValues(alpha: 0.75));
    stroke.color = color;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(c.dx, c.dy - s * 0.22), width: s * 0.3, height: s * 0.32),
      math.pi,
      math.pi,
      false,
      stroke,
    );
    final itemY = lerpDouble(c.dy - s * 0.28, c.dy + s * 0.02, e)!;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(c.dx, itemY), width: s * 0.16, height: s * 0.16),
        Radius.circular(s * 0.04),
      ),
      Paint()..color = color.withValues(alpha: 1 - 0.5 * e),
    );
    if (e > 0.35) {
      final pop = Curves.easeOutBack.transform(((e - 0.35) / 0.65).clamp(0.0, 1.0));
      final badge = Offset(c.dx + s * 0.26, c.dy - s * 0.24);
      canvas.drawCircle(badge, s * 0.09 * pop, Paint()..color = color);
      canvas.drawLine(badge + Offset(-s * 0.04, 0), badge + Offset(s * 0.04, 0), fill..color = Colors.white);
      canvas.drawLine(badge + Offset(0, -s * 0.04), badge + Offset(0, s * 0.04), fill..color = Colors.white);
    }
  }

  // 18 Follow
  void _follow(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: s * 0.88, height: s * 0.38),
      Radius.circular(s * 0.22),
    );
    canvas.drawRRect(pill, Paint()..color = color.withValues(alpha: 0.08 + 0.12 * e));
    canvas.drawRRect(pill, stroke..color = color.withValues(alpha: 0.45));
    final check = Path()
      ..moveTo(c.dx - s * 0.3, c.dy + s * 0.01)
      ..lineTo(c.dx - s * 0.22, c.dy + s * 0.1)
      ..lineTo(c.dx - s * 0.08, c.dy - s * 0.09);
    _trace(canvas, check, e, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.045
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color);
    _text(canvas, 'Following', Offset(c.dx + s * 0.1, c.dy), s * 0.13, color.withValues(alpha: 0.4 + 0.6 * e));
  }

  // 19 Pendulum
  void _pendulum(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, Paint dim, double t) {
    final pivot = Offset(c.dx, c.dy - s * 0.36);
    final angle = math.sin(t * math.pi * 2) * 0.5;
    final bob = pivot + Offset(math.sin(angle) * s * 0.52, math.cos(angle) * s * 0.52);
    canvas.drawArc(
      Rect.fromCircle(center: pivot, radius: s * 0.52),
      math.pi / 2 - 0.55,
      1.1,
      false,
      dim,
    );
    canvas.drawLine(pivot, bob, stroke..color = color.withValues(alpha: 0.75));
    stroke.color = color;
    canvas.drawCircle(pivot, s * 0.035, fill);
    canvas.drawCircle(bob, s * 0.085, fill);
  }

  // 20 Download
  void _download(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final ring = Rect.fromCircle(center: c, radius: s * 0.32);
    canvas.drawArc(ring, -math.pi / 2, math.pi * 2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.035
      ..color = color.withValues(alpha: 0.22));
    canvas.drawArc(ring, -math.pi / 2, math.pi * 1.85 * e, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round
      ..color = color);
    final drop = lerpDouble(-s * 0.08, s * 0.08, e)!;
    canvas.drawLine(Offset(c.dx, c.dy - s * 0.17 + drop), Offset(c.dx, c.dy + s * 0.06 + drop), stroke);
    final chevron = Path()
      ..moveTo(c.dx - s * 0.09, c.dy - s * 0.03 + drop)
      ..lineTo(c.dx, c.dy + s * 0.06 + drop)
      ..lineTo(c.dx + s * 0.09, c.dy - s * 0.03 + drop);
    canvas.drawPath(chevron, stroke);
    canvas.drawLine(
      Offset(c.dx - s * 0.15, c.dy + s * 0.22),
      Offset(c.dx + s * 0.15, c.dy + s * 0.22),
      stroke,
    );
  }

  // 21 Twist Lines
  void _twistLines(Canvas canvas, double s, Offset c, Paint stroke, double t) {
    for (var i = 0; i < 5; i++) {
      final path = Path();
      final phase = t * math.pi * 2 + i * 0.65;
      final amplitude = s * (0.08 + i * 0.012);
      for (var x = 0; x <= 42; x++) {
        final n = x / 42;
        final px = c.dx - s * 0.35 + n * s * 0.7;
        final envelope = math.sin(n * math.pi);
        final py = c.dy + math.sin(n * math.pi * 3 + phase) * amplitude * envelope;
        final offsetY = (i - 2) * s * 0.055;
        if (x == 0) {
          path.moveTo(px, py + offsetY);
        } else {
          path.lineTo(px, py + offsetY);
        }
      }
      canvas.drawPath(
        path,
        stroke
          ..color = color.withValues(alpha: 0.35 + (i / 5) * 0.45)
          ..strokeWidth = s * 0.045,
      );
    }
    stroke.color = color;
  }

  // 22 Favorite
  void _favorite(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final star = _starPath(c, s * 0.3 * (0.8 + 0.2 * e), 5);
    canvas.drawPath(star, Paint()..color = color.withValues(alpha: 0.28 * e));
    canvas.drawPath(star, stroke..color = color.withValues(alpha: 0.7));
    stroke.color = color;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-math.pi * 0.12 * e);
    canvas.translate(-c.dx, -c.dy);
    canvas.drawPath(star, Paint()..color = color.withValues(alpha: 0.95 * e));
    canvas.restore();
    for (var i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + i * math.pi * 2 / 5;
      canvas.drawLine(
        _polar(c, s * 0.4, angle),
        _polar(c, s * (0.4 + 0.04 * math.sin(math.pi * t)), angle),
        Paint()
          ..color = color.withValues(alpha: 0.4 * math.sin(math.pi * t))
          ..strokeWidth = s * 0.025
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  // 23 Dot Ring
  void _dotRing(Canvas canvas, double s, Offset c, Paint fill, double t) {
    for (var i = 0; i < 12; i++) {
      final phase = t * math.pi * 2 + i * math.pi / 6;
      final r = s * 0.31 + math.sin(phase) * s * 0.025;
      final dot = _polar(c, r, i * math.pi / 6);
      final size = s * 0.03 + s * 0.02 * (0.5 + 0.5 * math.sin(phase));
      fill.color = color.withValues(alpha: 0.25 + 0.75 * (0.5 + 0.5 * math.sin(phase)));
      canvas.drawCircle(dot, size, fill);
    }
  }

  // 24 Mute
  void _mute(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final speaker = Path()
      ..moveTo(c.dx - s * 0.3, c.dy - s * 0.1)
      ..lineTo(c.dx - s * 0.2, c.dy - s * 0.1)
      ..lineTo(c.dx - s * 0.04, c.dy - s * 0.24)
      ..lineTo(c.dx - s * 0.04, c.dy + s * 0.24)
      ..lineTo(c.dx - s * 0.2, c.dy + s * 0.1)
      ..lineTo(c.dx - s * 0.3, c.dy + s * 0.1)
      ..close();
    canvas.drawPath(speaker, stroke);
    for (var i = 0; i < 2; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: s * (0.18 + i * 0.12)),
        -math.pi / 4,
        math.pi / 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.04
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: (1 - e) * (0.8 - i * 0.2)),
      );
    }
    final slash = Path()
      ..moveTo(c.dx + s * 0.1, c.dy - s * 0.3)
      ..lineTo(c.dx + s * 0.32, c.dy + s * 0.28);
    _trace(canvas, slash, e, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.055
      ..strokeCap = StrokeCap.round
      ..color = color);
  }

  // 25 Stepper
  void _stepper(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: s * 0.86, height: s * 0.38),
      Radius.circular(s * 0.19),
    );
    canvas.drawRRect(pill, stroke..color = color.withValues(alpha: 0.55));
    stroke.color = color;
    final left = Offset(c.dx - s * 0.27, c.dy);
    final right = Offset(c.dx + s * 0.27, c.dy);
    canvas.drawCircle(left, s * 0.1, stroke);
    canvas.drawCircle(right, s * 0.1, stroke);
    canvas.drawLine(left + Offset(-s * 0.04, 0), left + Offset(s * 0.04, 0), stroke);
    canvas.drawLine(right + Offset(-s * 0.04, 0), right + Offset(s * 0.04, 0), stroke);
    canvas.drawLine(right + Offset(0, -s * 0.04), right + Offset(0, s * 0.04), stroke);
    _text(canvas, e > 0.5 ? '4' : '3', c, s * 0.16, color);
  }

  // 26 Page Dots
  void _pageDots(Canvas canvas, double s, Offset c, Paint fill, double t) {
    final positions = [
      c.dx - s * 0.24,
      c.dx - s * 0.08,
      c.dx + s * 0.08,
      c.dx + s * 0.24,
    ];
    final cursor = (math.sin(t * math.pi * 2 - math.pi / 2) * 0.5 + 0.5) * 3;
    for (var i = 0; i < 4; i++) {
      if ((i - cursor).abs() < 0.6) {
        final width = s * 0.16 * (1 - ((i - cursor).abs() / 0.6) * 0.4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(positions[i], c.dy), width: width, height: s * 0.075),
            Radius.circular(s * 0.05),
          ),
          Paint()..color = color,
        );
      } else {
        canvas.drawCircle(Offset(positions[i], c.dy), s * 0.04, fill..color = color.withValues(alpha: 0.25));
      }
    }
  }

  // 27 Star Trace
  void _starTrace(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final path = _starPath(c, s * 0.32, 5);
    _trace(canvas, path, _ease(t), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color);
    if (t > 0.75) {
      canvas.drawCircle(c, s * 0.03, Paint()..color = color.withValues(alpha: (t - 0.75) * 4));
    }
  }

  // 28 Notify
  void _notify(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final shake = math.sin(t * math.pi * 8) * 0.12 * (1 - e);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(shake);
    final bell = Path()
      ..moveTo(-s * 0.22, s * 0.18)
      ..cubicTo(-s * 0.18, s * 0.14, -s * 0.18, -s * 0.02, -s * 0.15, -s * 0.12)
      ..cubicTo(-s * 0.1, -s * 0.28, s * 0.1, -s * 0.28, s * 0.15, -s * 0.12)
      ..cubicTo(s * 0.18, -s * 0.02, s * 0.18, s * 0.14, s * 0.22, s * 0.18)
      ..close();
    canvas.drawPath(bell, stroke);
    canvas.drawLine(Offset(-s * 0.22, s * 0.18), Offset(s * 0.22, s * 0.18), stroke);
    canvas.drawCircle(Offset(0, s * 0.26), s * 0.055, fill);
    canvas.restore();
    if (e > 0.1) {
      final pop = Curves.easeOutBack.transform(e);
      canvas.drawCircle(Offset(c.dx + s * 0.25, c.dy - s * 0.25), s * 0.075 * pop, Paint()..color = color);
    }
  }

  // 29 Refresh
  void _refresh(Canvas canvas, double s, Offset c, Paint stroke, double t) {
    final e = _ease(t);
    final r = s * 0.3;
    final endAngle = -math.pi / 2 + math.pi * 1.75 * e;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2, math.pi * 1.75 * e, false, stroke);
    final tip = _polar(c, r, endAngle);
    final tangent = endAngle + math.pi / 2;
    final back = _polar(tip, s * 0.12, tangent + 2.5);
    final other = _polar(tip, s * 0.12, tangent - 2.5);
    final head = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(back.dx, back.dy)
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(other.dx, other.dy);
    canvas.drawPath(head, stroke);
  }

  // 30 Lock
  void _lock(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(c.dx, c.dy + s * 0.12), width: s * 0.52, height: s * 0.4),
      Radius.circular(s * 0.1),
    );
    canvas.drawRRect(body, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawRRect(body, stroke);
    final lift = -s * 0.08 * e;
    final shackle = Path()
      ..moveTo(c.dx - s * 0.15, c.dy - s * 0.05 + lift)
      ..cubicTo(c.dx - s * 0.15, c.dy - s * 0.35 + lift, c.dx + s * 0.15, c.dy - s * 0.35 + lift,
          c.dx + s * 0.15, c.dy - s * 0.05 + lift);
    canvas.drawPath(shackle, stroke);
    canvas.drawCircle(Offset(c.dx, c.dy + s * 0.12), s * 0.045, fill);
    canvas.drawLine(Offset(c.dx, c.dy + s * 0.15), Offset(c.dx, c.dy + s * 0.22), stroke);
  }

  // 31 Dot Grid
  void _dotGrid(Canvas canvas, double s, Offset c, Paint fill, double t) {
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        final phase = t * math.pi * 2 + (row + col) * 0.7;
        final radius = s * (0.045 + 0.02 * (0.5 + 0.5 * math.sin(phase)));
        final offset = Offset(
          c.dx + (col - 1) * s * 0.2,
          c.dy + (row - 1) * s * 0.2,
        );
        fill.color = color.withValues(alpha: 0.35 + 0.65 * (0.5 + 0.5 * math.sin(phase)));
        canvas.drawCircle(offset, radius, fill);
      }
    }
  }

  // 32 Add
  void _add(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    canvas.drawCircle(c, s * 0.33, Paint()..color = color.withValues(alpha: 0.1 * e));
    canvas.drawCircle(c, s * 0.33, stroke..color = color.withValues(alpha: 0.45));
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(math.pi / 4 * e);
    canvas.drawLine(Offset(-s * 0.15, 0), Offset(s * 0.15, 0), stroke..color = color);
    canvas.drawLine(Offset(0, -s * 0.15), Offset(0, s * 0.15), stroke);
    canvas.restore();
  }

  // 33 Constellation
  void _constellation(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final nodes = [
      Offset(c.dx - s * 0.3, c.dy - s * 0.13),
      Offset(c.dx + s * 0.12, c.dy - s * 0.3),
      Offset(c.dx + s * 0.28, c.dy + s * 0.07),
      Offset(c.dx - s * 0.06, c.dy + s * 0.27),
      Offset(c.dx - s * 0.33, c.dy + s * 0.18),
    ];
    final links = [[0, 1], [1, 2], [2, 3], [3, 4], [4, 0], [0, 2]];
    final e = _ease(t);
    for (var i = 0; i < links.length; i++) {
      final a = links[i][0];
      final b = links[i][1];
      final start = nodes[a];
      final end = nodes[b];
      final local = ((e * links.length) - i).clamp(0.0, 1.0);
      canvas.drawLine(
        start,
        Offset.lerp(start, end, local)!,
        Paint()
          ..color = color.withValues(alpha: 0.35)
          ..strokeWidth = s * 0.025
          ..strokeCap = StrokeCap.round,
      );
    }
    for (var i = 0; i < nodes.length; i++) {
      final on = (e * nodes.length - i).clamp(0.0, 1.0);
      canvas.drawCircle(nodes[i], s * (0.035 + 0.02 * on), Paint()..color = color.withValues(alpha: 0.3 + 0.7 * on));
    }
  }

  // 34 Pin
  void _pin(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final dy = -s * 0.12 * (1 - e);
    final shadowWidth = s * 0.28 * (0.6 + 0.4 * e);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(c.dx, c.dy + s * 0.32), width: shadowWidth, height: s * 0.06),
      Paint()..color = color.withValues(alpha: 0.12),
    );
    canvas.save();
    canvas.translate(0, dy);
    final needle = Path()
      ..moveTo(c.dx, c.dy - s * 0.04)
      ..lineTo(c.dx, c.dy + s * 0.22);
    canvas.drawPath(needle, stroke);
    final body = Path()
      ..moveTo(c.dx - s * 0.17, c.dy - s * 0.26)
      ..lineTo(c.dx + s * 0.17, c.dy - s * 0.26)
      ..lineTo(c.dx + s * 0.07, c.dy - s * 0.04)
      ..lineTo(c.dx - s * 0.07, c.dy - s * 0.04)
      ..close();
    canvas.drawPath(body, stroke);
    canvas.drawLine(Offset(c.dx - s * 0.17, c.dy - s * 0.31), Offset(c.dx + s * 0.17, c.dy - s * 0.31), stroke);
    canvas.restore();
  }

  // 35 Thumbs Up
  void _thumbsUp(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final bounce = math.sin(math.pi * e) * s * 0.04;
    canvas.save();
    canvas.translate(0, -bounce);
    final cuff = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(c.dx - s * 0.25, c.dy + s * 0.1), width: s * 0.13, height: s * 0.27),
      Radius.circular(s * 0.03),
    );
    canvas.drawRRect(cuff, stroke);
    final hand = Path()
      ..moveTo(c.dx - s * 0.16, c.dy - s * 0.03)
      ..lineTo(c.dx + s * 0.02, c.dy - s * 0.05)
      ..cubicTo(c.dx + s * 0.05, c.dy - s * 0.2, c.dx + s * 0.08, c.dy - s * 0.28, c.dx + s * 0.16, c.dy - s * 0.26)
      ..cubicTo(c.dx + s * 0.22, c.dy - s * 0.25, c.dx + s * 0.2, c.dy - s * 0.1, c.dx + s * 0.16, c.dy - s * 0.02)
      ..cubicTo(c.dx + s * 0.28, c.dy, c.dx + s * 0.34, c.dy + s * 0.1, c.dx + s * 0.28, c.dy + s * 0.19)
      ..cubicTo(c.dx + s * 0.25, c.dy + s * 0.26, c.dx + s * 0.06, c.dy + s * 0.27, c.dx - s * 0.16, c.dy + s * 0.23)
      ..close();
    canvas.drawPath(hand, Paint()..color = color.withValues(alpha: 0.12 * e));
    canvas.drawPath(hand, stroke);
    canvas.restore();
  }

  // 36 Square Trace
  void _squareTrace(Canvas canvas, double s, Offset c, Paint stroke, Paint fill, double t) {
    final e = _ease(t);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: s * 0.58, height: s * 0.58),
      Radius.circular(s * 0.14),
    );
    final path = Path()..addRRect(rect);
    canvas.drawRRect(rect, Paint()..color = color.withValues(alpha: 0.08 * e));
    canvas.drawRRect(rect, stroke..color = color.withValues(alpha: 0.18));
    _trace(canvas, path, e, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color);
    stroke.color = color;
  }

  // ── Geometry helpers ────────────────────────────────────────────────────
  Path _heartPath(Offset center, double r) {
    final p = Path();
    final x = center.dx;
    final y = center.dy - r * 0.25;
    p.moveTo(x, y + r * 0.9);
    p.cubicTo(x - r * 1.25, y + r * 0.2, x - r * 1.1, y - r * 0.75, x - r * 0.45, y - r * 0.55);
    p.cubicTo(x - r * 0.15, y - r * 0.45, x, y - r * 0.15, x, y);
    p.cubicTo(x, y - r * 0.15, x + r * 0.15, y - r * 0.45, x + r * 0.45, y - r * 0.55);
    p.cubicTo(x + r * 1.1, y - r * 0.75, x + r * 1.25, y + r * 0.2, x, y + r * 0.9);
    p.close();
    return p;
  }

  Path _bookmarkPath(Offset c, double s) {
    return Path()
      ..moveTo(c.dx - s * 0.19, c.dy - s * 0.28)
      ..lineTo(c.dx + s * 0.19, c.dy - s * 0.28)
      ..lineTo(c.dx + s * 0.19, c.dy + s * 0.3)
      ..lineTo(c.dx, c.dy + s * 0.16)
      ..lineTo(c.dx - s * 0.19, c.dy + s * 0.3)
      ..close();
  }

  Path _starPath(Offset c, double radius, int points) {
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : radius * 0.44;
      final angle = -math.pi / 2 + i * math.pi / points;
      final point = _polar(c, r, angle);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  void _trace(Canvas canvas, Path path, double fraction, Paint paint) {
    if (fraction <= 0) return;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * fraction.clamp(0.0, 1.0)),
        paint,
      );
    }
  }

  void _text(Canvas canvas, String value, Offset center, double size, Color color) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, center - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  bool shouldRepaint(covariant MomentPainter old) =>
      old.moment != moment ||
      old.progress != progress ||
      old.color != color ||
      old.active != active;
}

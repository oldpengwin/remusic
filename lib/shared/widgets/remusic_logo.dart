import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_strings.dart';

// The ReMusic logo mark + optional wordmark.
// Uses the PNG assets you'll drop into assets/images/.
// Falls back to the SVG-equivalent CustomPaint if the asset isn't loaded yet.
//
// Sizes map to AppDimensions logo constants:
//   large  = 88px  (onboarding hero)
//   medium = 60px  (payment screen)
//   small  = 38px  (app bar / header rows)
//   mini   = 30px  (cleanser screen)

enum LogoSize { large, medium, small, mini }

class RemusicLogo extends StatelessWidget {
  final LogoSize size;
  final bool     show_wordmark; // show "ReMusic" text next to icon

  const RemusicLogo({
    super.key,
    this.size          = LogoSize.small,
    this.show_wordmark = false,
  });

  double get _dim {
    switch (size) {
      case LogoSize.large:  return AppDimensions.logo_large;
      case LogoSize.medium: return AppDimensions.logo_medium;
      case LogoSize.small:  return AppDimensions.logo_small;
      case LogoSize.mini:   return AppDimensions.logo_mini;
    }
  }

  double get _border_r {
    switch (size) {
      case LogoSize.large:  return AppDimensions.logo_border_r_large;
      case LogoSize.medium: return AppDimensions.logo_border_r_medium;
      case LogoSize.small:  return AppDimensions.logo_border_r_small;
      case LogoSize.mini:   return AppDimensions.logo_border_r_mini;
    }
  }

  double get _wordmark_font {
    switch (size) {
      case LogoSize.large:  return 28;
      case LogoSize.medium: return 22;
      case LogoSize.small:  return 20;
      case LogoSize.mini:   return 16;
    }
  }

  @override
  Widget build(BuildContext context) {
    final is_dark = Theme.of(context).brightness == Brightness.dark;
    final asset   = is_dark
        ? 'assets/images/logo_dark.png'
        : 'assets/images/logo_light.png';

    final logo = Container(
      width:        _dim,
      height:       _dim,
      decoration: BoxDecoration(
        color:        AppColors.logo_bg(context),
        borderRadius: BorderRadius.circular(_border_r),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_border_r),
        child: Image.asset(
          asset,
          width:  _dim,
          height: _dim,
          fit:    BoxFit.contain,
          errorBuilder: (_, __, ___) => _FallbackLogoMark(
            size:     _dim,
            bg:       AppColors.logo_bg(context),
            fg:       AppColors.logo_note(context),
            border_r: _border_r,
          ),
        ),
      ),
    );

    if (!show_wordmark) return logo;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        logo,
        const SizedBox(width: 10),
        Text(
          AppStrings.app_name,
          style: TextStyle(
            fontFamily:  'Monomakh',
            fontSize:    _wordmark_font,
            fontWeight:  FontWeight.w500,
            color:       AppColors.text1(context),
          ),
        ),
      ],
    );
  }
}

// ── Fallback logo mark (CustomPaint) ─────────────────────────────────────────
// Rendered if the PNG asset hasn't been added yet.
// Matches the prototype: three eighth-note clefs arranged in a recycling-
// inspired triangle, tails facing inward to create a spiral.

class _FallbackLogoMark extends StatelessWidget {
  final double size;
  final Color  bg;
  final Color  fg;
  final double border_r;

  const _FallbackLogoMark({
    required this.size,
    required this.bg,
    required this.fg,
    required this.border_r,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  size,
      height: size,
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: BorderRadius.circular(border_r),
      ),
      child: CustomPaint(
        painter: _LogoPainter(fg: fg, size: size),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final Color  fg;
  final double size;

  _LogoPainter({required this.fg, required this.size});

  @override
  void paint(Canvas canvas, Size canvas_size) {
    final paint = Paint()
      ..color = fg
      ..style = PaintingStyle.fill;

    final s   = size;
    final cx  = s / 2;
    final cy  = s / 2;

    // Three note heads arranged in a triangle (recycling-inspired)
    // Each head is an ellipse, with a stem extending toward the center

    final head_rx = s * 0.12;
    final head_ry = s * 0.09;
    final stem_w  = s * 0.065;
    final stem_h  = s * 0.32;

    // Note 1 — bottom left
    final n1x = cx - s * 0.18;
    final n1y = cy + s * 0.20;
    _draw_note(canvas, paint, n1x, n1y, head_rx, head_ry, stem_w, stem_h,
        angle: 0.3);

    // Note 2 — bottom right
    final n2x = cx + s * 0.18;
    final n2y = cy + s * 0.20;
    _draw_note(canvas, paint, n2x, n2y, head_rx, head_ry, stem_w, stem_h,
        angle: -0.3);

    // Note 3 — top center
    final n3x = cx;
    final n3y = cy - s * 0.22;
    _draw_note(canvas, paint, n3x, n3y, head_rx, head_ry, stem_w, stem_h,
        angle: 0.0, flip: true);

    // Beam connecting all three (horizontal bar at top of stems)
    final beam_paint = Paint()
      ..color = fg
      ..style = PaintingStyle.fill
      ..strokeWidth = stem_w;

    final beam_rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy - s * 0.03),
        width:  s * 0.52,
        height: stem_w,
      ),
      Radius.circular(stem_w / 2),
    );
    canvas.drawRRect(beam_rect, paint);
  }

  void _draw_note(
    Canvas canvas,
    Paint paint,
    double x,
    double y,
    double rx,
    double ry,
    double stem_w,
    double stem_h, {
    double angle = 0.0,
    bool   flip  = false,
  }) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);

    // Note head (ellipse)
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
      paint,
    );

    // Stem
    final stem_rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        rx - stem_w,
        flip ? 0 : -stem_h,
        stem_w,
        stem_h,
      ),
      Radius.circular(stem_w / 2),
    );
    canvas.drawRRect(stem_rect, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) =>
      old.fg != fg || old.size != size;
}
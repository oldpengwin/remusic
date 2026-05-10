import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/models/taste_vector_model.dart';
import '../../../data/models/rec_song_model.dart';
import '../../../domain/services/atlas_layout_service.dart';

// The Artist Connection Atlas canvas.
// Renders nodes (artists), edges (similarity), user dot, and trail
// using CustomPaint — zero widget rebuilds per frame during animation.
//
// The user dot pulses using a single AnimationController.
// Layout recomputes when taste vector or weights change (not per frame).

class ArtistAtlasCanvas extends StatefulWidget {
  final TasteVectorModel       taste;
  final SliderWeights          weights;
  final List<AtlasTrailPoint>  trail;
  final bool                   is_online;

  const ArtistAtlasCanvas({
    super.key,
    required this.taste,
    required this.weights,
    required this.trail,
    required this.is_online,
  });

  @override
  State<ArtistAtlasCanvas> createState() => _ArtistAtlasCanvasState();
}

class _ArtistAtlasCanvasState extends State<ArtistAtlasCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse_ctrl = AnimationController(
    vsync:    this,
    duration: const Duration(milliseconds: 2000),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse_ctrl.dispose();
    super.dispose();
  }

  List<Color> _node_colors(BuildContext context) {
    final is_dark = Theme.of(context).brightness == Brightness.dark;
    return is_dark
        ? [
            AppColorsDark.muted_blue,
            AppColorsDark.rosy_granite,
            AppColorsDark.blue_slate,
            AppColorsDark.muted_purple,
            AppColorsDark.charcoal_blue,
            AppColorsDark.ashy_purple,
            AppColorsDark.accent_cyan,
          ]
        : [
            AppColorsLight.pastel_green,
            AppColorsLight.camel,
            AppColorsLight.dusty_olive,
            AppColorsLight.dry_sage,
            AppColorsLight.pastel_green,
            AppColorsLight.camel,
            AppColorsLight.dusty_olive,
          ];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        AppColors.card_bg(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border(context), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            AppStrings.atlas_title,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    20,
              fontWeight:  FontWeight.w500,
              color:       AppColors.text2(context),
            ),
          ),

          const SizedBox(height: 4),

          Text(
            AppStrings.atlas_body,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   13,
              color:      AppColors.text4(context),
              height:     1.5,
            ),
          ),

          // Legend
          const SizedBox(height: 8),
          _AtlasLegend(),

          const SizedBox(height: 12),

          // Canvas
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: AppDimensions.atlas_canvas_height,
              color:  AppColors.card_dark_bg(context),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(
                    constraints.maxWidth,
                    AppDimensions.atlas_canvas_height,
                  );
                  final layout = AtlasLayoutService.instance.compute(
                    taste:       widget.taste,
                    weights:     widget.weights,
                    trail:       widget.trail,
                    node_colors: _node_colors(context),
                    canvas_size: size,
                  );

                  return AnimatedBuilder(
                    animation: _pulse_ctrl,
                    builder: (_, __) => CustomPaint(
                      size:    size,
                      painter: _AtlasPainter(
                        layout:      layout,
                        pulse_value: _pulse_ctrl.value,
                        user_color:  AppColors.accent(context),
                        edge_color:  AppColors.text4(context),
                        label_color: AppColors.text4(context),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Source indicator
          _SourceIndicator(is_online: widget.is_online),

          const SizedBox(height: 16),

          // How it works
          _HowItWorks(),
        ],
      ),
    );
  }
}

// ── CustomPainter ─────────────────────────────────────────────────────────────

class _AtlasPainter extends CustomPainter {
  final AtlasLayout layout;
  final double      pulse_value; // 0.0–1.0 for user dot glow
  final Color       user_color;
  final Color       edge_color;
  final Color       label_color;

  _AtlasPainter({
    required this.layout,
    required this.pulse_value,
    required this.user_color,
    required this.edge_color,
    required this.label_color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Edges
    final edge_paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1;
    for (final edge in layout.edges) {
      edge_paint.color = edge_color.withOpacity(edge.opacity);
      canvas.drawLine(edge.from, edge.to, edge_paint);
    }

    // 2. Trail dots
    final trail_paint = Paint()..style = PaintingStyle.fill;
    for (final dot in layout.trail) {
      trail_paint.color = user_color.withOpacity(dot.opacity);
      canvas.drawCircle(dot.position, dot.size / 2, trail_paint);
    }

    // 3. Artist nodes
    final node_paint  = Paint()..style = PaintingStyle.fill;
    final label_paint = TextPainter(textDirection: TextDirection.ltr);

    for (final node in layout.nodes) {
      node_paint.color = node.color.withOpacity(0.70);
      canvas.drawCircle(node.offset, node.size / 2, node_paint);

      // Label below node
      label_paint.text = TextSpan(
        text: node.name,
        style: TextStyle(
          fontFamily: 'Monomakh',
          fontSize:   9,
          color:      label_color,
        ),
      );
      label_paint.layout(maxWidth: 80);
      label_paint.paint(
        canvas,
        Offset(
          node.x - label_paint.width / 2,
          node.y + node.size / 2 + 2,
        ),
      );
    }

    // 4. User dot with pulse glow
    final glow_radius = AppDimensions.atlas_you_size / 2 +
        4 + pulse_value * 5;
    final glow_paint = Paint()
      ..style  = PaintingStyle.fill
      ..color  = user_color.withOpacity(0.15 + pulse_value * 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(layout.user_pos, glow_radius, glow_paint);

    // White border
    final border_paint = Paint()
      ..style       = PaintingStyle.stroke
      ..color       = Colors.white
      ..strokeWidth = 2;
    final dot_paint = Paint()
      ..style = PaintingStyle.fill
      ..color = user_color;

    canvas.drawCircle(layout.user_pos, AppDimensions.atlas_you_size / 2, dot_paint);
    canvas.drawCircle(layout.user_pos, AppDimensions.atlas_you_size / 2, border_paint);
  }

  @override
  bool shouldRepaint(covariant _AtlasPainter old) =>
      old.pulse_value != pulse_value ||
      old.layout.user_pos != layout.user_pos;
}

// ── Legend ─────────────────────────────────────────────────────────────────────

class _AtlasLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _LegendItem(
          color:   AppColors.accent(context),
          label:   AppStrings.atlas_you,
          bordered: true,
        ),
        const SizedBox(width: 16),
        _LegendItem(
          color:   AppColors.accent(context).withOpacity(0.4),
          label:   AppStrings.atlas_trail,
        ),
        const SizedBox(width: 16),
        _LegendItem(
          color:   AppColors.text4(context),
          label:   AppStrings.atlas_artists,
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color  color;
  final String label;
  final bool   bordered;

  const _LegendItem({
    required this.color,
    required this.label,
    this.bordered = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width:  10,
          height: 10,
          decoration: BoxDecoration(
            color:  color,
            shape:  BoxShape.circle,
            border: bordered
                ? Border.all(color: Colors.white, width: 1.5)
                : null,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Monomakh',
            fontSize:   11,
            color:      AppColors.text4(context),
          ),
        ),
      ],
    );
  }
}

// ── Source indicator ──────────────────────────────────────────────────────────

class _SourceIndicator extends StatelessWidget {
  final bool is_online;
  const _SourceIndicator({required this.is_online});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color:        AppColors.input_bg(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.atlas_source_label,
                style: TextStyle(
                  fontFamily:  'Monomakh',
                  fontSize:    12,
                  fontWeight:  FontWeight.w500,
                  color:       AppColors.text2(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                AppStrings.atlas_source_sub,
                style: TextStyle(
                  fontFamily: 'Monomakh',
                  fontSize:   11,
                  color:      AppColors.text4(context),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color:        is_online
                  ? AppColors.keep_green(context)
                  : AppColors.text4(context),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              is_online
                  ? AppStrings.atlas_status_online
                  : AppStrings.atlas_status_offline,
              style: const TextStyle(
                fontFamily:  'Monomakh',
                fontSize:    11,
                color:       Colors.white,
                fontWeight:  FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── How it works ──────────────────────────────────────────────────────────────

class _HowItWorks extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        AppColors.input_bg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border(context), width: 0.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            size:  18,
            color: AppColors.accent(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.how_title,
                  style: TextStyle(
                    fontFamily:  'Monomakh',
                    fontSize:    14,
                    fontWeight:  FontWeight.w500,
                    color:       AppColors.text2(context),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.how_body,
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   14,
                    color:      AppColors.text3(context),
                    height:     1.7,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/motion/ui_moment.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../data/models/taste_vector_model.dart';
import '../../../data/models/rec_song_model.dart';
import '../../../domain/services/atlas_layout_service.dart';
import '../../../shared/widgets/moments/moment_glyph.dart';

// The Artist Connection Atlas canvas.
// Renders nodes (artists), edges (similarity), user dot, and trail
// using CustomPaint — zero widget rebuilds per frame during animation.
//
// Layout uses compute_sync() on every AnimatedBuilder frame (fast, cached)
// and triggers warm_artist_cache() / compute_async() when taste or weights
// change so the artist dataset stays current without blocking the UI.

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
  late final AnimationController _pulse_ctrl;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    // The map breathes slowly: one clock, and the layout is computed once per
    // build, not once per frame as the original pulse did.
    _pulse_ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
    // Pre-warm artist cache on first render
    AtlasLayoutService.instance.warm_artist_cache();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce == _reduceMotion) return;
    _reduceMotion = reduce;
    if (reduce) {
      _pulse_ctrl.stop();
      _pulse_ctrl.value = 0.35;
    } else {
      _pulse_ctrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(ArtistAtlasCanvas old) {
    super.didUpdateWidget(old);
    // When taste or weights change, trigger an async artist cache refresh
    // so the next compute_sync frame picks up updated node data.
    if (old.taste != widget.taste || old.weights != widget.weights) {
      AtlasLayoutService.instance.warm_artist_cache();
    }
  }

  @override
  void dispose() {
    _pulse_ctrl.dispose();
    super.dispose();
  }

  List<Color> _node_colors(BuildContext context) {
    // The atlas canvas is always the dark listening surface, so its nodes use
    // the light-on-dark brand palette regardless of the app theme.
    return const [
      Color(0xFF9FAEBE),
      Color(0xFF84828F),
      Color(0xFF536271),
      Color(0xFF6A687A),
      Color(0xFF66D6B0),
      Color(0xFFF1EEE5),
      Color(0xFF2AC8D6),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MomentGlyph(
                moment: UiMoment.constellation,
                size: 28,
                color: AppColors.accent(context),
                initialActive: true,
                interactive: false,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.atlas_title, style: AppTextStyles.h4(context)),
                    const SizedBox(height: 2),
                    Text(
                      AppStrings.atlas_body,
                      style: AppTextStyles.body_small(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const _AtlasLegend(key: null),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: Container(
              height: AppDimensions.atlas_canvas_height,
              color: AppColors.card_dark_bg(context),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(
                    constraints.maxWidth,
                    AppDimensions.atlas_canvas_height,
                  );

                  final layout = AtlasLayoutService.instance.compute_sync(
                    taste: widget.taste,
                    weights: widget.weights,
                    trail: widget.trail,
                    node_colors: _node_colors(context),
                    canvas_size: size,
                  );

                  return Stack(
                    children: [
                      RepaintBoundary(
                        child: CustomPaint(
                          size: size,
                          painter: _AtlasPainter(
                            layout: layout,
                            pulse: _pulse_ctrl,
                            user_color: AppColors.accent(context),
                            edge_color: const Color(0xFF929A86),
                            label_color: const Color(0xFFB8C0B0),
                          ),
                        ),
                      ),
                      if (layout.nodes.isEmpty)
                        Positioned.fill(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 28),
                              child: Text(
                                'Keep songs to start drawing your map. Artists appear as their audio features resolve.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.body_small(context).copyWith(
                                  color: AppColors.card_dark_t2(context),
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SourceIndicator(is_online: widget.is_online),
          const SizedBox(height: AppSpacing.md),
          _HowItWorks(),
        ],
      ),
    );
  }
}

// ── CustomPainter ─────────────────────────────────────────────────────────────

class _AtlasPainter extends CustomPainter {
  final AtlasLayout layout;
  final Animation<double> pulse;
  final Color       user_color;
  final Color       edge_color;
  final Color       label_color;

  _AtlasPainter({
    required this.layout,
    required this.pulse,
    required this.user_color,
    required this.edge_color,
    required this.label_color,
  }) : super(repaint: pulse);

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Edges
    final edge_paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1;
    for (final edge in layout.edges) {
      edge_paint.color = edge_color.withValues(alpha: edge.opacity * 0.75);
      canvas.drawLine(edge.from, edge.to, edge_paint);
    }

    // 2. Trail dots
    final trail_paint = Paint()..style = PaintingStyle.fill;
    for (final dot in layout.trail) {
      trail_paint.color = user_color.withValues(alpha: dot.opacity);
      canvas.drawCircle(dot.position, dot.size / 2, trail_paint);
    }

    // 3. Artist nodes + labels
    final node_paint  = Paint()..style = PaintingStyle.fill;
    final label_paint = TextPainter(textDirection: TextDirection.ltr);

    for (final node in layout.nodes) {
      node_paint.color = node.color.withValues(alpha: 0.8);
      canvas.drawCircle(node.offset, node.size / 2, node_paint);
      canvas.drawCircle(
        node.offset,
        node.size / 2 + 2.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = node.color.withValues(alpha: 0.18),
      );

      label_paint.text = TextSpan(
        text: node.name,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 9,
          fontWeight: FontWeight.w500,
          color: label_color,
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

    // 4. User dot with pulse glow. With no artist nodes yet, the empty-state
    // copy occupies the canvas centre; drawing the user dot there would sit on
    // top of the sentence.
    if (layout.nodes.isEmpty) return;

    final pulse_value = pulse.value;
    final glow_radius = AppDimensions.atlas_you_size / 2 + 4 + pulse_value * 5;
    final glow_paint  = Paint()
      ..style      = PaintingStyle.fill
      ..color      = user_color.withValues(alpha: 0.15 + pulse_value * 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(layout.user_pos, glow_radius, glow_paint);

    final border_paint = Paint()
      ..style       = PaintingStyle.stroke
      ..color       = Colors.white
      ..strokeWidth = 2;
    final dot_paint = Paint()..style = PaintingStyle.fill..color = user_color;

    canvas.drawCircle(layout.user_pos, AppDimensions.atlas_you_size / 2, dot_paint);
    canvas.drawCircle(layout.user_pos, AppDimensions.atlas_you_size / 2, border_paint);
  }

  @override
  bool shouldRepaint(covariant _AtlasPainter old) => true;
}

// ── Legend ─────────────────────────────────────────────────────────────────────

class _AtlasLegend extends StatelessWidget {
  const _AtlasLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _LegendItem(color: AppColors.accent(context), label: AppStrings.atlas_you, bordered: true),
        const SizedBox(width: AppSpacing.md),
        _LegendItem(
          color: AppColors.accent(context).withValues(alpha: 0.4),
          label: AppStrings.atlas_trail,
        ),
        const SizedBox(width: AppSpacing.md),
        _LegendItem(color: AppColors.inkMuted(context), label: AppStrings.atlas_artists),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color  color;
  final String label;
  final bool   bordered;

  const _LegendItem({required this.color, required this.label, this.bordered = false});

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
            border: bordered ? Border.all(color: Colors.white, width: 1.5) : null,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.label_small(context).copyWith(fontSize: 10.5),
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt(context),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.atlas_source_label, style: AppTextStyles.label_small(context)),
                const SizedBox(height: 2),
                Text(AppStrings.atlas_source_sub, style: AppTextStyles.body_small(context).copyWith(fontSize: 10.5)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: is_online
                  ? AppColors.positiveSoft(context)
                  : AppColors.surface(context),
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: is_online
                    ? AppColors.positive(context).withValues(alpha: 0.3)
                    : AppColors.line(context),
              ),
            ),
            child: Text(
              is_online ? AppStrings.atlas_status_online : AppStrings.atlas_status_offline,
              style: AppTextStyles.label_small(context).copyWith(
                fontSize: 10,
                color: is_online ? AppColors.positive(context) : AppColors.inkMuted(context),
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
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded, size: 18, color: AppColors.accent(context)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.how_title, style: AppTextStyles.label(context)),
                const SizedBox(height: 4),
                Text(
                  AppStrings.how_body,
                  style: AppTextStyles.body_small(context).copyWith(height: 1.55),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/motion/ui_moment.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../data/models/taste_vector_model.dart';
import '../../../shared/widgets/charts.dart';
import '../../../shared/widgets/moments/moment_glyph.dart';

/// Taste portrait: the four core audio features as a radar shape plus readable
/// values. Values are the running average of the songs the user kept.
class TasteProfileCard extends StatelessWidget {
  final TasteVectorModel taste;

  const TasteProfileCard({super.key, required this.taste});

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.inkMuted(context);
    final features = [
      ('Mood', taste.valence_pct),
      ('Energy', taste.energy_pct),
      ('Dance', taste.danceability_pct),
      ('Acoustic', taste.acousticness_pct),
    ];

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
                moment: UiMoment.dotRing,
                size: 28,
                color: AppColors.accent(context),
                initialActive: true,
                loop: true,
                duration: const Duration(seconds: 12),
                interactive: false,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your taste portrait', style: AppTextStyles.h4(context)),
                    const SizedBox(height: 2),
                    Text(
                      taste.n_samples == 0
                          ? 'Keep songs to give this shape a memory.'
                          : 'Built from ${taste.n_samples} kept song${taste.n_samples == 1 ? '' : 's'}.',
                      style: AppTextStyles.body_small(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 340;
              final radar = TasteRadarChart(
                valence: taste.valence,
                energy: taste.energy,
                danceability: taste.danceability,
                acousticness: taste.acousticness,
                size: narrow ? 196 : 210,
              );
              final values = Column(
                children: [
                  for (final feature in features)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _Meter(
                        label: feature.$1,
                        value: feature.$2,
                        color: AppColors.accent(context),
                        muted: muted,
                      ),
                    ),
                  if (taste.n_samples == 0)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Values start at the ReMusic blend until you keep a few songs.',
                        style: AppTextStyles.body_small(context).copyWith(
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              );
              if (narrow) {
                return Column(
                  children: [
                    radar,
                    const SizedBox(height: AppSpacing.sm),
                    values,
                  ],
                );
              }
              return Row(
                children: [
                  radar,
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: values),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Meter extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final Color muted;

  const _Meter({
    required this.label,
    required this.value,
    required this.color,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: AppTextStyles.body_small(context))),
            Text(
              '$value%',
              style: AppTextStyles.label_small(context).copyWith(
                color: AppColors.ink(context),
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value / 100),
            duration: AppMotion.emphasized,
            curve: AppMotion.enter,
            builder: (_, animated, __) => LinearProgressIndicator(
              value: animated,
              minHeight: 5,
              backgroundColor: muted.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
      ],
    );
  }
}

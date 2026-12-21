import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/motion/ui_moment.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../data/models/taste_vector_model.dart';
import '../../../shared/widgets/moments/moment_glyph.dart';

/// Four sliders that bias the recommendation score. Changing a value updates the
/// atlas immediately; recommendations re-query after the view model's debounce.
class WeightSliders extends StatelessWidget {
  final SliderWeights weights;
  final void Function(String dimension, double value) on_weight_changed;

  const WeightSliders({
    super.key,
    required this.weights,
    required this.on_weight_changed,
  });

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
                moment: UiMoment.slider,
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
                    Text(AppStrings.sliders_title, style: AppTextStyles.h4(context)),
                    const SizedBox(height: 2),
                    Text(AppStrings.sliders_body, style: AppTextStyles.body_small(context)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _WeightSlider(
            label: AppStrings.weight_happiness,
            dimension: 'valence',
            value: weights.valence,
            onChanger: on_weight_changed,
          ),
          _WeightSlider(
            label: AppStrings.weight_energy,
            dimension: 'energy',
            value: weights.energy,
            onChanger: on_weight_changed,
          ),
          _WeightSlider(
            label: AppStrings.weight_danceability,
            dimension: 'danceability',
            value: weights.danceability,
            onChanger: on_weight_changed,
          ),
          _WeightSlider(
            label: AppStrings.weight_acoustic,
            dimension: 'acousticness',
            value: weights.acousticness,
            onChanger: on_weight_changed,
          ),
        ],
      ),
    );
  }
}

class _WeightSlider extends StatelessWidget {
  final String label;
  final String dimension;
  final double value;
  final void Function(String, double) onChanger;

  const _WeightSlider({
    required this.label,
    required this.dimension,
    required this.value,
    required this.onChanger,
  });

  @override
  Widget build(BuildContext context) {
    final rounded = value.round();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Semantics(
        label: '$label weight',
        value: '$rounded percent',
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text(label, style: AppTextStyles.body(context))),
                Text('$rounded%', style: AppTextStyles.label_small(context)),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
                activeTrackColor: AppColors.accent(context),
                inactiveTrackColor: AppColors.line(context),
                thumbColor: AppColors.accent(context),
              ),
              child: Slider(
                value: value.clamp(0, 100),
                min: 0,
                max: 100,
                divisions: 20,
                label: '$rounded%',
                onChanged: (next) => onChanger(dimension, next),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

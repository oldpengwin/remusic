import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../data/models/taste_vector_model.dart';

// Four sliders that adjust how much each audio feature dimension
// influences the recommendation scoring.
// Each slider is 0–100. Default 50 (equal weight).
// Slider changes are reported via onWeightChanged immediately —
// the view model debounces recommendation re-fetching.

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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        AppColors.card_bg(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border(context), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.sliders_title,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    20,
              fontWeight:  FontWeight.w500,
              color:       AppColors.text2(context),
            ),
          ),

          const SizedBox(height: 4),

          Text(
            AppStrings.sliders_body,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   13,
              color:      AppColors.text4(context),
            ),
          ),

          const SizedBox(height: 16),

          _WeightSlider(
            label:      AppStrings.weight_happiness,
            dimension:  'valence',
            value:      weights.valence,
            on_changed: on_weight_changed,
            context:    context,
          ),
          _WeightSlider(
            label:      AppStrings.weight_energy,
            dimension:  'energy',
            value:      weights.energy,
            on_changed: on_weight_changed,
            context:    context,
          ),
          _WeightSlider(
            label:      AppStrings.weight_danceability,
            dimension:  'danceability',
            value:      weights.danceability,
            on_changed: on_weight_changed,
            context:    context,
          ),
          _WeightSlider(
            label:      AppStrings.weight_acoustic,
            dimension:  'acousticness',
            value:      weights.acousticness,
            on_changed: on_weight_changed,
            context:    context,
          ),
        ],
      ),
    );
  }
}

class _WeightSlider extends StatelessWidget {
  final String   label;
  final String   dimension;
  final double   value;
  final void Function(String, double) on_changed;
  final BuildContext context;

  const _WeightSlider({
    required this.label,
    required this.dimension,
    required this.value,
    required this.on_changed,
    required this.context,
  });

  @override
  Widget build(BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Monomakh',
                  fontSize:   15,
                  color:      AppColors.text2(ctx),
                ),
              ),
              Text(
                '${value.round()}%',
                style: TextStyle(
                  fontFamily: 'Monomakh',
                  fontSize:   13,
                  color:      AppColors.text4(ctx),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          SliderTheme(
            data: SliderTheme.of(ctx).copyWith(
              trackHeight:  AppDimensions.slider_track_h,
              thumbShape:   const RoundSliderThumbShape(
                enabledThumbRadius: AppDimensions.slider_thumb / 2,
              ),
            ),
            child: Slider(
              value:    value,
              min:      0,
              max:      100,
              onChanged:(v) => on_changed(dimension, v),
            ),
          ),
        ],
      ),
    );
  }
}
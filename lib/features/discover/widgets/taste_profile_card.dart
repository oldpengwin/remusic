import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/models/taste_vector_model.dart';

// Displays the user's current taste profile as four horizontal bar charts.
// Values are percentages derived from the EMA taste vector.
// Bars animate smoothly when the taste vector updates on keep decisions.

class TasteProfileCard extends StatelessWidget {
  final TasteVectorModel taste;

  const TasteProfileCard({super.key, required this.taste});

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
            AppStrings.taste_title,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    20,
              fontWeight:  FontWeight.w500,
              color:       AppColors.text2(context),
            ),
          ),

          const SizedBox(height: 14),

          _TasteBar(
            label:   AppStrings.taste_happiness,
            percent: taste.valence_pct,
            context: context,
          ),
          _TasteBar(
            label:   AppStrings.taste_energy,
            percent: taste.energy_pct,
            context: context,
          ),
          _TasteBar(
            label:   AppStrings.taste_danceability,
            percent: taste.danceability_pct,
            context: context,
          ),
          _TasteBar(
            label:   AppStrings.taste_acoustic,
            percent: taste.acousticness_pct,
            context: context,
          ),

          const SizedBox(height: 10),

          Text(
            taste.n_samples > 0
                ? '${AppStrings.taste_based_fmt.replaceFirst('{n}', '${taste.n_samples}')}'
                : 'Keep songs to build your taste profile',
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   12,
              color:      AppColors.text4(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _TasteBar extends StatelessWidget {
  final String label;
  final int    percent;
  final BuildContext context;

  const _TasteBar({
    required this.label,
    required this.percent,
    required this.context,
  });

  @override
  Widget build(BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   13,
              color:      AppColors.text2(ctx),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: percent / 100),
                    duration: const Duration(milliseconds: 500),
                    curve:    Curves.easeOutCubic,
                    builder: (_, value, __) => LinearProgressIndicator(
                      value:           value,
                      minHeight:       6,
                      backgroundColor: AppColors.progress_track(ctx),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.accent(ctx),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 38,
                child: Text(
                  '$percent%',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily:  'Monomakh',
                    fontSize:    13,
                    fontWeight:  FontWeight.w500,
                    color:       AppColors.text1(ctx),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
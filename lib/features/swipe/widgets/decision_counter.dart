
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/models/decision_model.dart';

class DecisionCounter extends StatelessWidget {
  final SessionState session;

  const DecisionCounter({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final pct       = (session.total_decisions / AppDimensions.free_tier_limit).clamp(0.0, 1.0);
    final remaining = session.songs_until_cleanser;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
      ),
      child: Column(
        children: [
          // Label
          Text(
            AppStrings.decisions_label,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   14,
              color:      AppColors.text4(context),
            ),
          ),

          const SizedBox(height: 4),

          // Counter number
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${session.total_decisions}',
                style: TextStyle(
                  fontFamily:  'Monomakh',
                  fontSize:    42,
                  fontWeight:  FontWeight.w500,
                  color:       AppColors.text1(context),
                  height:      1.0,
                ),
              ),
              if (!session.is_premium)
                Text(
                  ' / 300',
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   22,
                    color:      AppColors.text4(context),
                    height:     1.0,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 8),

          // Progress bar (free tier only)
          if (!session.is_premium)
            Center(
              child: SizedBox(
                width:  AppDimensions.progress_bar_max_w,
                height: AppDimensions.progress_bar_h,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value:            pct,
                    backgroundColor:  AppColors.progress_track(context),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.progress_fill(context),
                    ),
                  ),
                ),
              ),
            ),

          const SizedBox(height: 6),

          // Until cleanser label
          Text(
            '$remaining song${remaining != 1 ? 's' : ''} until ear bath',
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   13,
              color:      AppColors.text4(context),
            ),
          ),
        ],
      ),
    );
  }
}

// Helper extension on AppDimensions — avoids importing formula directly
extension _Dims on AppDimensions {
  static double free_tier_progress_pct(int total) =>
      (total / 300).clamp(0.0, 1.0);

  static int songs_until_cleanser(int session_decisions) {
    final remaining = 10 - (session_decisions % 10);
    return remaining == 0 ? 10 : remaining;
  }
}
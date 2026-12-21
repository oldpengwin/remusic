import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../data/models/decision_model.dart';

/// A slim strip between the header and the sleeve: total decisions, free-tier
/// progress and the countdown to the next ear bath. No decorative ring.
class DecisionCounter extends StatelessWidget {
  final SessionState session;

  const DecisionCounter({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final remaining = session.songs_until_cleanser;
    final progress = session.is_premium
        ? 1.0
        : (session.total_decisions / AppDimensions.free_tier_limit).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface(context).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '${session.total_decisions}',
                style: AppTextStyles.numeric(context, size: 26),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  session.is_premium
                      ? 'decisions · unlimited'
                      : 'of ${AppDimensions.free_tier_limit} decisions',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body_small(context),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: remaining == 0
                      ? AppColors.accentSoft(context)
                      : AppColors.surfaceAlt(context),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.spa_outlined,
                      size: 13,
                      color: remaining == 0
                          ? AppColors.accent(context)
                          : AppColors.inkMuted(context),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      remaining == 0 ? 'Ear bath ready' : 'Ear bath in $remaining',
                      style: AppTextStyles.label_small(context).copyWith(
                        color: remaining == 0
                            ? AppColors.accent(context)
                            : AppColors.inkMuted(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: AppMotion.emphasized,
              curve: AppMotion.enter,
              builder: (_, value, __) => LinearProgressIndicator(
                value: value,
                minHeight: 4,
                backgroundColor: AppColors.surfaceAlt(context),
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.accent(context),
                ),
              ),
            ),
          ),
          if (!session.is_premium) ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                session.total_decisions >= AppDimensions.free_tier_limit
                    ? 'Free cleanse complete · keep going with one purchase'
                    : '${session.total_decisions} of ${AppDimensions.free_tier_limit} free decisions',
                style: AppTextStyles.label_small(context).copyWith(
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

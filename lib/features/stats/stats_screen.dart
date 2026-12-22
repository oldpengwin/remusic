import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/motion/ui_moment.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/charts.dart';
import '../../shared/widgets/moments/moment_glyph.dart';
import '../../shared/widgets/remusic_button.dart';
import '../../shared/widgets/remusic_page.dart';
import 'stats_view_model.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(stats_view_model_provider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stats_view_model_provider);
    return ReMusicPageScaffold(
      maxContentWidth: 1000,
      child: Column(
        children: [
          ReMusicHeader(
            title: 'Your logbook',
            subtitle: 'A private record of every keep and clear.',
            onBack: () => context.pop(),
          ),
          Expanded(
            child: state.when(
              loading: () => const Center(child: _LoadingGlyph()),
              error: (error, stack) => _ErrorState(
                onRetry: () =>
                    ref.read(stats_view_model_provider.notifier).refresh(),
              ),
              data: (data) => _LogbookContent(state: data),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingGlyph extends StatelessWidget {
  const _LoadingGlyph();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MomentGlyph(
          moment: UiMoment.dotRing,
          size: 40,
          color: AppColors.accent(context),
          initialActive: true,
          loop: true,
          interactive: false,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('Reading your logbook…', style: AppTextStyles.body_small(context)),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('We couldn’t read the logbook.', style: AppTextStyles.h3(context)),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your decisions are still on this device. Try opening it again.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body_small(context),
            ),
            const SizedBox(height: AppSpacing.lg),
            RemusicButton(
              label: 'Try again',
              variant: ButtonVariant.secondary,
              onTap: onRetry,
              expand: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _LogbookContent extends StatelessWidget {
  final StatsState state;

  const _LogbookContent({required this.state});

  @override
  Widget build(BuildContext context) {
    final clearRate = state.cleaned_pct;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.screen_h_padding,
        AppSpacing.sm,
        AppDimensions.screen_h_padding,
        AppSpacing.xxxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface(context),
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: Border.all(color: AppColors.line(context)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 300;
                final chart = OutcomeDonut(
                  cleared: state.deleted_count,
                  kept: state.kept_count,
                  size: narrow ? 144 : 166,
                  centerTop: state.total_decisions == 0 ? '—' : '$clearRate%',
                  centerBottom: 'clear rate',
                );
                final metrics = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MetricRow(
                      color: AppColors.negative(context),
                      label: 'Cleared',
                      value: '${state.deleted_count}',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _MetricRow(
                      color: AppColors.positive(context),
                      label: 'Kept',
                      value: '${state.kept_count}',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _MetricRow(
                      color: AppColors.accent(context),
                      label: 'Protected',
                      value: '${state.protected_count}',
                    ),
                  ],
                );
                if (narrow) {
                  return Column(
                    children: [
                      chart,
                      const SizedBox(height: AppSpacing.lg),
                      metrics,
                    ],
                  );
                }
                return Row(
                  children: [
                    chart,
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(child: metrics),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _BigFact(
                  label: 'Library decisions',
                  value: '${state.total_decisions}',
                  note: state.total_decisions == 0
                      ? 'Your first swipe will start the record.'
                      : 'Since you started the cleanse.',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _BigFact(
                  label: 'Space freed',
                  value: state.storage_display,
                  note: 'From cleared tracks.',
                ),
              ),
            ],
          ),
          if (!state.is_premium) ...[
            const SizedBox(height: AppSpacing.lg),
            _FreeTierPanel(state: state),
          ],
          if (state.achievements.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text('Milestones', style: AppTextStyles.section_label(context)),
            const SizedBox(height: AppSpacing.xs),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface(context),
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(color: AppColors.line(context)),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < state.achievements.length; i++) ...[
                    _AchievementRow(item: state.achievements[i]),
                    if (i < state.achievements.length - 1)
                      Divider(height: 1, color: AppColors.line(context)),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          RemusicButton(
            label: 'Back to your library',
            leading_icon: Icons.arrow_back_rounded,
            onTap: () => context.pop(),
          ),
          if (state.show_upgrade_cta) ...[
            const SizedBox(height: AppSpacing.xs),
            RemusicButton(
              label: 'Keep the cleanse going',
              leading_icon: Icons.lock_open_rounded,
              variant: ButtonVariant.secondary,
              onTap: () => context.push(AppRoutes.payment),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final Color color;
  final String label;
  final String value;

  const _MetricRow({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: Text(label, style: AppTextStyles.body(context))),
        Text(value, style: AppTextStyles.numeric(context, size: 22)),
      ],
    );
  }
}

class _BigFact extends StatelessWidget {
  final String label;
  final String value;
  final String note;

  const _BigFact({
    required this.label,
    required this.value,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.label_small(context)),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppTextStyles.h2(context)),
          ),
          const SizedBox(height: 6),
          Text(note, style: AppTextStyles.body_small(context).copyWith(fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _FreeTierPanel extends StatelessWidget {
  final StatsState state;

  const _FreeTierPanel({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Free cleanse', style: AppTextStyles.label(context)),
              const Spacer(),
              Text(
                '${state.total_decisions} / ${AppDimensions.free_tier_limit}',
                style: AppTextStyles.numeric(context, size: 16),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: state.free_tier_progress),
              duration: AppMotion.emphasized,
              curve: AppMotion.enter,
              builder: (_, value, __) => LinearProgressIndicator(
                value: value,
                minHeight: 6,
                backgroundColor: AppColors.surfaceAlt(context),
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent(context)),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            state.total_decisions >= AppDimensions.free_tier_limit
                ? 'The ${AppDimensions.free_tier_limit} free decisions are used. Your logbook stays yours.'
                : '${state.free_tier_remaining} decisions left in the free cleanse.',
            style: AppTextStyles.body_small(context),
          ),
        ],
      ),
    );
  }
}

class _AchievementRow extends StatelessWidget {
  final AchievementItem item;

  const _AchievementRow({required this.item});

  IconData _icon() {
    switch (item.icon_name) {
      case 'music_note':
        return Icons.music_note_rounded;
      case 'delete':
        return Icons.delete_outline_rounded;
      case 'star':
        return Icons.star_outline_rounded;
      case 'trophy':
        return Icons.emoji_events_outlined;
      default:
        return Icons.check_circle_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(_icon(), size: 20, color: AppColors.accent(context)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: AppTextStyles.label(context)),
                const SizedBox(height: 2),
                Text(item.description, style: AppTextStyles.body_small(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

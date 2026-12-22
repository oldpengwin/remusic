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
import '../../shared/widgets/remusic_responsive.dart';
import '../../shared/widgets/tab_bar_widget.dart';
import '../stats/stats_view_model.dart';

/// The "You" tab: the logbook at a glance, then the doors to settings, privacy
/// and the Motion Lab. It is deliberately quieter than the swipe screen.
class YouScreen extends ConsumerStatefulWidget {
  const YouScreen({super.key});

  @override
  ConsumerState<YouScreen> createState() => _YouScreenState();
}

class _YouScreenState extends ConsumerState<YouScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(stats_view_model_provider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(stats_view_model_provider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: AppContentWidth(
          maxWidth: 1000,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= AppBreakpoints.twoPane;
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  AppDimensions.screen_h_padding,
                  AppSpacing.xs,
                  AppDimensions.screen_h_padding,
                  MediaQuery.paddingOf(context).bottom +
                      kTabBarSpace +
                      AppSpacing.lg,
                ),
                children: [
                  _buildHeader(context),
                  const SizedBox(height: AppSpacing.lg),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: _buildSummary(stats)),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(flex: 4, child: _buildDoors(context)),
                      ],
                    )
                  else ...[
                    _buildSummary(stats),
                    const SizedBox(height: AppSpacing.xl),
                    _buildDoors(context),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  _buildFooter(context),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('You', style: AppTextStyles.h2(context)),
              Text(
                'Your library, your numbers, your doors.',
                style: AppTextStyles.body_small(context),
              ),
            ],
          ),
        ),
        RemusicIconButton(
          icon: Icons.settings_rounded,
          semantic_label: 'Open settings',
          filled: true,
          onTap: () => context.push(AppRoutes.settings),
        ),
      ],
    );
  }

  Widget _buildSummary(AsyncValue<StatsState> stats) {
    return stats.when(
      loading: () => const _SummaryLoading(),
      error: (_, __) => _SummaryError(
        onRetry: () =>
            ref.read(stats_view_model_provider.notifier).refresh(),
      ),
      data: (state) => _SummaryCard(state: state),
    );
  }

  Widget _buildDoors(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your app', style: AppTextStyles.section_label(context)),
        const SizedBox(height: AppSpacing.xs),
        _Door(
          icon: Icons.show_chart_rounded,
          title: 'Full logbook',
          subtitle: 'Clear rate, milestones and space freed',
          onTap: () => context.push(AppRoutes.stats),
        ),
        _Door(
          icon: Icons.tune_rounded,
          title: 'Settings',
          subtitle: 'Services, haptics, audio and theme',
          onTap: () => context.push(AppRoutes.settings),
        ),
        _Door(
          icon: Icons.shield_outlined,
          title: 'Privacy',
          subtitle: 'What stays on this device',
          onTap: () => context.push(AppRoutes.privacy),
        ),
        _Door(
          icon: Icons.lock_open_rounded,
          title: 'Unlock unlimited',
          subtitle: 'One payment · no subscription',
          onTap: () => context.push(AppRoutes.payment),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Craft', style: AppTextStyles.section_label(context)),
        const SizedBox(height: AppSpacing.xs),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface(context),
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.line(context)),
          ),
          child: ListTile(
            minTileHeight: 74,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 6,
            ),
            leading: SizedBox(
              width: 44,
              height: 44,
              child: MomentGlyph(
                moment: UiMoment.orbitPair,
                size: 44,
                color: AppColors.accent(context),
                initialActive: true,
                loop: true,
                interactive: false,
              ),
            ),
            title: Text('Motion lab', style: AppTextStyles.label(context)),
            subtitle: Text(
              'The 36 small interactions behind ReMusic',
              style: AppTextStyles.body_small(context),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: AppColors.inkMuted(context),
            ),
            onTap: () => context.push(AppRoutes.motionLab),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Center(
      child: Text(
        'ReMusic · local-first · not affiliated with Spotify, Apple Music or Last.fm',
        textAlign: TextAlign.center,
        style: AppTextStyles.body_small(context).copyWith(fontSize: 10.5),
      ),
    );
  }
}

class _SummaryLoading extends StatelessWidget {
  const _SummaryLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 190,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: MomentGlyph(
        moment: UiMoment.dotRing,
        size: 36,
        color: AppColors.accent(context),
        initialActive: true,
        loop: true,
        interactive: false,
      ),
    );
  }
}

class _SummaryError extends StatelessWidget {
  final VoidCallback onRetry;

  const _SummaryError({required this.onRetry});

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
          Text('The logbook is taking a moment.', style: AppTextStyles.h4(context)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Your data is safe on this device.',
            style: AppTextStyles.body_small(context),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final StatsState state;

  const _SummaryCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.line(context)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surface(context),
            AppColors.surfaceAlt(context).withValues(alpha: 0.5),
          ],
        ),
      ),
      child: Row(
        children: [
          OutcomeDonut(
            cleared: state.deleted_count,
            kept: state.kept_count,
            size: 128,
            centerTop: state.total_decisions == 0 ? '—' : '${state.cleaned_pct}%',
            centerBottom: 'clear rate',
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your logbook', style: AppTextStyles.label_small(context)),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  state.total_decisions == 0
                      ? 'No decisions yet'
                      : '${state.total_decisions} decisions',
                  style: AppTextStyles.h3(context),
                ),
                const SizedBox(height: 4),
                Text(
                  state.total_decisions == 0
                      ? 'Swipe your first sleeve to begin.'
                      : '${state.deleted_count} cleared · ${state.kept_count} kept',
                  style: AppTextStyles.body_small(context),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        state.is_premium ? 'Unlimited' : '${state.free_tier_remaining} free left',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label_small(context).copyWith(
                          color: AppColors.accent(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    MomentGlyph(
                      moment: UiMoment.starTrace,
                      size: 28,
                      color: AppColors.accent(context),
                      active: state.deleted_count > 0,
                      initialActive: state.deleted_count > 0,
                      interactive: false,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Door extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _Door({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Material(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.lg),
              border: Border.all(color: AppColors.line(context)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt(context),
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                  child: Icon(icon, size: 19, color: AppColors.ink(context)),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTextStyles.label(context)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: AppTextStyles.body_small(context)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: AppColors.inkMuted(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

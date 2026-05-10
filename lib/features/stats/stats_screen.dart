import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/app_router.dart';
import '../../shared/widgets/animated_bg.dart';
import '../../shared/widgets/remusic_logo.dart';
import '../../shared/widgets/remusic_button.dart';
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
    final vm_state = ref.watch(stats_view_model_provider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const AnimatedBg(),
          SafeArea(
            child: Column(
              children: [
                // ── Header ─────────────────────────────────────────────────
                _StatsHeader(on_back: () => context.pop()),

                // ── Content ────────────────────────────────────────────────
                Expanded(
                  child: vm_state.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (e, _) => Center(
                      child: Text(
                        'Error loading stats: $e',
                        style: TextStyle(
                          fontFamily: 'Monomakh',
                          color: AppColors.text1(context),
                        ),
                      ),
                    ),
                    data: (state) => _StatsContent(state: state),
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

// ── Header ────────────────────────────────────────────────────────────────────

class _StatsHeader extends StatelessWidget {
  final VoidCallback on_back;
  const _StatsHeader({required this.on_back});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
        vertical:   12,
      ),
      child: Row(
        children: [
          RemusicIconButton(
            icon:            Icons.arrow_back_ios_new_rounded,
            on_tap:          on_back,
            semantics_label: 'Go back',
          ),
          const Spacer(),
          const RemusicLogo(size: LogoSize.small, show_wordmark: true),
          const Spacer(),
          // Placeholder to balance the row
          const SizedBox(width: AppDimensions.icon_btn),
        ],
      ),
    );
  }
}

// ── Content ───────────────────────────────────────────────────────────────────

class _StatsContent extends ConsumerWidget {
  final StatsState state;
  const _StatsContent({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            AppStrings.stats_title,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    26,
              fontWeight:  FontWeight.w500,
              color:       AppColors.text1(context),
            ),
          ),

          const SizedBox(height: 4),

          Text(
            state.is_premium
                ? AppStrings.stats_premium
                : AppStrings.stats_free,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   15,
              color:      AppColors.text3(context),
            ),
          ),

          const SizedBox(height: 20),

          // ── Stats grid ──────────────────────────────────────────────────
          _StatsGrid(state: state),

          const SizedBox(height: 16),

          // ── Free tier progress card ─────────────────────────────────────
          if (!state.is_premium)
            _FreeTierProgress(state: state),

          const SizedBox(height: 16),

          // ── Achievements ────────────────────────────────────────────────
          if (state.achievements.isNotEmpty) ...[
            Text(
              'Achievements',
              style: TextStyle(
                fontFamily:  'Monomakh',
                fontSize:    20,
                fontWeight:  FontWeight.w500,
                color:       AppColors.text2(context),
              ),
            ),

            const SizedBox(height: 12),

            ...state.achievements.map((a) => _AchievementRow(item: a)),

            const SizedBox(height: 16),
          ],

          // ── Continue / upgrade CTA ──────────────────────────────────────
          RemusicButton(
            label:  AppStrings.stats_continue,
            on_tap: () => context.pop(),
          ),

          if (state.show_upgrade_cta) ...[
            const SizedBox(height: 12),
            RemusicButton(
              label:   AppStrings.stats_upgrade,
              variant: ButtonVariant.danger,
              on_tap:  () => context.push(AppRoutes.payment),
            ),
          ],

          const SizedBox(height: AppDimensions.screen_v_padding),
        ],
      ),
    );
  }
}

// ── Stats grid ────────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  final StatsState state;
  const _StatsGrid({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon:  Icons.music_note_rounded,
                value: '${state.total_decisions}',
                label: AppStrings.stats_total,
              ),
            ),
            const SizedBox(width: AppDimensions.item_gap),
            Expanded(
              child: _StatCard(
                icon:  Icons.delete_rounded,
                value: '${state.deleted_count}',
                label: AppStrings.stats_deleted,
              ),
            ),
          ],
        ),

        const SizedBox(height: AppDimensions.item_gap),

        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon:  Icons.shield_rounded,
                value: '${state.protected_count}',
                label: AppStrings.stats_protected,
              ),
            ),
            const SizedBox(width: AppDimensions.item_gap),
            Expanded(
              child: _StatCard(
                icon:  Icons.auto_fix_high_rounded,
                value: '${state.cleaned_pct}%',
                label: AppStrings.stats_cleaned,
              ),
            ),
          ],
        ),

        const SizedBox(height: AppDimensions.item_gap),

        // Storage saved — full width
        _StatCard(
          icon:       Icons.storage_rounded,
          value:      state.storage_display,
          label:      AppStrings.stats_storage,
          full_width: true,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String   value;
  final String   label;
  final bool     full_width;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    this.full_width = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width:   full_width ? double.infinity : null,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        AppColors.card_bg(context),
        borderRadius: BorderRadius.circular(AppDimensions.stat_card_border_r),
        border: Border.all(color: AppColors.border(context), width: 0.5),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size:  AppDimensions.stat_icon_size,
            color: AppColors.text2(context),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    AppDimensions.stat_num_font,
              fontWeight:  FontWeight.w500,
              color:       AppColors.text1(context),
              height:      1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   13,
              color:      AppColors.text4(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Free tier progress ────────────────────────────────────────────────────────

class _FreeTierProgress extends StatelessWidget {
  final StatsState state;
  const _FreeTierProgress({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        AppColors.progress_card(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.stats_free_progress,
                style: TextStyle(
                  fontFamily: 'Monomakh',
                  fontSize:   15,
                  color:      AppColors.upgrade_fg(context),
                ),
              ),
              Text(
                '${state.total_decisions} / 300',
                style: TextStyle(
                  fontFamily: 'Monomakh',
                  fontSize:   14,
                  color:      AppColors.upgrade_sub(context),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: state.free_tier_progress),
              duration: const Duration(milliseconds: 800),
              curve:    Curves.easeOutCubic,
              builder: (_, value, __) => LinearProgressIndicator(
                value:           value,
                minHeight:       8,
                backgroundColor: AppColors.card_dark_bg(context),
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.upgrade_fg(context),
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            state.total_decisions >= 300
                ? AppStrings.stats_ready
                : '${state.free_tier_remaining} decisions remaining',
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   12,
              color:      AppColors.upgrade_sub(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Achievement row ────────────────────────────────────────────────────────────

class _AchievementRow extends StatelessWidget {
  final AchievementItem item;
  const _AchievementRow({required this.item});

  IconData _icon() {
    switch (item.icon_name) {
      case 'music_note': return Icons.music_note_rounded;
      case 'delete':     return Icons.delete_rounded;
      case 'star':       return Icons.star_rounded;
      case 'trophy':     return Icons.emoji_events_rounded;
      default:           return Icons.check_circle_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color:        AppColors.achievement_bg(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            _icon(),
            size:  22,
            color: AppColors.achievement_fg(context),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: TextStyle(
                  fontFamily:  'Monomakh',
                  fontSize:    15,
                  fontWeight:  FontWeight.w500,
                  color:       AppColors.achievement_fg(context),
                ),
              ),
              Text(
                item.description,
                style: TextStyle(
                  fontFamily: 'Monomakh',
                  fontSize:   13,
                  color:      AppColors.achievement_fg(context)
                      .withOpacity(0.75),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

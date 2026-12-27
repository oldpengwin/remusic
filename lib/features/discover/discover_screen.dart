import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/motion/ui_moment.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/models/rec_song_model.dart';
import '../../domain/services/audio_analysis_service.dart';
import '../../shared/widgets/moments/moment_glyph.dart';
import '../../shared/widgets/remusic_logo.dart';
import '../../shared/widgets/remusic_button.dart';
import '../../shared/widgets/remusic_page.dart';
import '../../shared/widgets/remusic_responsive.dart';
import '../../shared/widgets/tab_bar_widget.dart';
import 'discover_view_model.dart';
import 'widgets/artist_atlas_canvas.dart';
import 'widgets/mixes_section.dart';
import 'widgets/rec_song_row.dart';
import 'widgets/taste_profile_card.dart';
import 'widgets/weight_sliders.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(discover_view_model_provider.notifier).refresh_taste();
    });
  }

  Future<void> _addToFound(RecSongModel rec) async {
    try {
      await ref
          .read(discover_view_model_provider.notifier)
          .add_to_found_playlist(rec);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${rec.title} added to found using ReMusic')),
      );
    } catch (error, stack) {
      debugPrint('[discover] add to found failed: $error\n$stack');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('We couldn’t add that track. Check the connection and try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(discover_view_model_provider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: state.when(
        loading: () => const _DiscoverLoader(),
        error: (error, stack) => _DiscoverError(
          onRetry: () =>
              ref.read(discover_view_model_provider.notifier).refresh_taste(),
        ),
        data: (data) => _buildContent(context, data),
      ),
    );
  }

  Widget _buildContent(BuildContext context, DiscoverState state) {
    final vm = ref.read(discover_view_model_provider.notifier);
    return AppContentWidth(
      maxWidth: 1100,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= AppBreakpoints.twoPane) {
            return _buildWideContent(context, state, vm);
          }
          return _buildCompactContent(context, state, vm);
        },
      ),
    );
  }

  Widget _buildCompactContent(
    BuildContext context,
    DiscoverState state,
    DiscoverViewModel vm,
  ) {
    final bottom = MediaQuery.paddingOf(context).bottom + kTabBarSpace + AppSpacing.lg;

    return CustomScrollView(
      slivers: [
        _buildHeaderSliver(context),
        SliverToBoxAdapter(
          child: MixesSection(
            mixes: state.mixes,
            onShuffle: vm.refresh_mixes,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.screen_h_padding,
              AppSpacing.sm,
              AppDimensions.screen_h_padding,
              0,
            ),
            child: TasteProfileCard(taste: state.taste),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.screen_h_padding,
              AppSpacing.sm,
              AppDimensions.screen_h_padding,
              0,
            ),
            child: WeightSliders(
              weights: state.weights,
              on_weight_changed: (dim, value) =>
                  vm.update_weight(dimension: dim, value: value),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.screen_h_padding,
              AppSpacing.sm,
              AppDimensions.screen_h_padding,
              0,
            ),
            child: ArtistAtlasCanvas(
              taste: state.taste,
              weights: state.weights,
              trail: vm.atlas_trail,
              is_online: state.is_online,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.screen_h_padding,
              AppSpacing.xl,
              AppDimensions.screen_h_padding,
              AppSpacing.sm,
            ),
            child: _buildRecHeader(context, state),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screen_h_padding,
            ),
            child: _buildRecContent(context, state),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: bottom)),
      ],
    );
  }

  Widget _buildWideContent(
    BuildContext context,
    DiscoverState state,
    DiscoverViewModel vm,
  ) {
    final bottom =
        MediaQuery.paddingOf(context).bottom + kTabBarSpace + AppSpacing.lg;
    return CustomScrollView(
      slivers: [
        _buildHeaderSliver(context),
        SliverToBoxAdapter(
          child: MixesSection(
            mixes: state.mixes,
            onShuffle: vm.refresh_mixes,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.screen_h_padding,
              AppSpacing.sm,
              AppDimensions.screen_h_padding,
              0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TasteProfileCard(taste: state.taste),
                      const SizedBox(height: AppSpacing.sm),
                      WeightSliders(
                        weights: state.weights,
                        on_weight_changed: (dim, value) =>
                            vm.update_weight(dimension: dim, value: value),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ArtistAtlasCanvas(
                        taste: state.taste,
                        weights: state.weights,
                        trail: vm.atlas_trail,
                        is_online: state.is_online,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _buildRecHeader(context, state),
                      const SizedBox(height: AppSpacing.sm),
                      _buildRecContent(context, state),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: bottom)),
      ],
    );
  }

  Widget _buildHeaderSliver(BuildContext context) {
    return SliverToBoxAdapter(
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screen_h_padding,
            AppSpacing.xs,
            AppDimensions.screen_h_padding,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              const RemusicLogo(size: LogoSize.small),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Discover', style: AppTextStyles.h2(context)),
                    Text(
                      'Taste, mapped. Not a generic feed.',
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
          ),
        ),
      ),
    );
  }

  Widget _buildRecHeader(BuildContext context, DiscoverState state) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.rec_title, style: AppTextStyles.h3(context)),
              const SizedBox(height: 2),
              Text(
                state.lastfm_connected
                    ? 'Matched from your taste, then widened by Last.fm.'
                    : 'Matched from your taste profile on this device.',
                style: AppTextStyles.body_small(context),
              ),
            ],
          ),
        ),
        if (!state.is_loading_recs && state.recommendations.isNotEmpty)
          ReMusicPill(
            label: '${state.recommendations.length} found',
            color: AppColors.accent(context),
          ),
      ],
    );
  }

  Widget _buildRecContent(BuildContext context, DiscoverState state) {
    if (state.is_loading_recs) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: _SmallLoader()),
      );
    }
    if (state.recommendations.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface(context),
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: AppColors.line(context)),
          ),
          child: Column(
            children: [
              MomentGlyph(
                moment: UiMoment.constellation,
                size: 58,
                color: AppColors.accent(context),
                initialActive: true,
                interactive: false,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Your atlas needs a few keeps first.',
                style: AppTextStyles.h4(context),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Keep songs on the Clear tab. ReMusic uses those audio features to shape this surface.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body_small(context),
              ),
              const SizedBox(height: AppSpacing.md),
              RemusicButton(
                label: 'Back to Clear',
                leading_icon: Icons.auto_awesome_rounded,
                expand: false,
                onTap: () => context.go(AppRoutes.swipe),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        for (final rec in state.recommendations)
          RecSongRow(
            rec: rec,
            on_play: rec.preview_url != null
                ? () => AudioAnalysisService.instance
                    .play_preview_url(rec.preview_url!)
                : null,
            on_add: rec.adds_to_found_playlist
                ? () => _addToFound(rec)
                : null,
          ),
      ],
    );
  }
}

class _DiscoverLoader extends StatelessWidget {
  const _DiscoverLoader();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MomentGlyph(
              moment: UiMoment.constellation,
              size: 48,
              color: AppColors.accent(context),
              initialActive: true,
              loop: true,
              interactive: false,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('Drawing your taste map…', style: AppTextStyles.body_small(context)),
          ],
        ),
      ),
    );
  }
}

class _SmallLoader extends StatelessWidget {
  const _SmallLoader();

  @override
  Widget build(BuildContext context) {
    return MomentGlyph(
      moment: UiMoment.dotRing,
      size: 34,
      color: AppColors.accent(context),
      initialActive: true,
      loop: true,
      interactive: false,
    );
  }
}

class _DiscoverError extends StatelessWidget {
  final VoidCallback onRetry;

  const _DiscoverError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('We couldn’t shape Discover.', style: AppTextStyles.h3(context)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Your taste profile is still on this device. Try loading it again.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body_small(context),
              ),
              const SizedBox(height: AppSpacing.lg),
              RemusicButton(
                label: 'Try again',
                variant: ButtonVariant.secondary,
                expand: false,
                onTap: onRetry,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

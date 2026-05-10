import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/app_router.dart';
import '../../shared/widgets/remusic_logo.dart';
import '../../shared/widgets/remusic_button.dart';
import 'discover_view_model.dart';
import 'widgets/taste_profile_card.dart';
import 'widgets/weight_sliders.dart';
import 'widgets/rec_song_row.dart';
import 'widgets/artist_atlas_canvas.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  @override
  void initState() {
    super.initState();
    // Refresh taste vector when tab is opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(discover_view_model_provider.notifier).refresh_taste();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm_state = ref.watch(discover_view_model_provider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: vm_state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:   (e, _) => Center(
          child: Text(
            'Unable to load discover: $e',
            style: TextStyle(
              fontFamily: 'Monomakh',
              color:      AppColors.text1(context),
            ),
          ),
        ),
        data: (state) => _build_content(context, state),
      ),
    );
  }

  Widget _build_content(BuildContext context, DiscoverState state) {
    final vm = ref.read(discover_view_model_provider.notifier);

    return CustomScrollView(
      slivers: [
        // ── Header ──────────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screen_h_padding,
                vertical:   12,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const RemusicLogo(
                    size:          LogoSize.small,
                    show_wordmark: true,
                  ),
                  RemusicIconButton(
                    icon:            Icons.tune_rounded,
                    on_tap:          () => context.push(AppRoutes.settings),
                    semantics_label: 'Open settings',
                  ),
                ],
              ),
            ),
          ),
        ),

        // ── Title ────────────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screen_h_padding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.discover_title,
                  style: TextStyle(
                    fontFamily:  'Monomakh',
                    fontSize:    26,
                    fontWeight:  FontWeight.w500,
                    color:       AppColors.text1(context),
                    height:      1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppStrings.discover_body,
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   15,
                    color:      AppColors.text3(context),
                    height:     1.6,
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),

        // ── Taste profile card ────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screen_h_padding,
            ),
            child: TasteProfileCard(taste: state.taste),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 16)),

        // ── Weight sliders ────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screen_h_padding,
            ),
            child: WeightSliders(
              weights:          state.weights,
              on_weight_changed:(dim, val) =>
                  vm.update_weight(dimension: dim, value: val),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 16)),

        // ── Recommendations ───────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screen_h_padding,
            ),
            child: Text(
              AppStrings.rec_title,
              style: TextStyle(
                fontFamily:  'Monomakh',
                fontSize:    20,
                fontWeight:  FontWeight.w500,
                color:       AppColors.text2(context),
              ),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 14)),

        if (state.is_loading_recs)
          const SliverToBoxAdapter(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child:   CircularProgressIndicator(),
              ),
            ),
          )
        else if (state.recommendations.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screen_h_padding,
              ),
              child: Text(
                'Keep some songs on the Clear tab to unlock recommendations.',
                style: TextStyle(
                  fontFamily: 'Monomakh',
                  fontSize:   14,
                  color:      AppColors.text4(context),
                  height:     1.6,
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screen_h_padding,
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) => RecSongRow(
                  rec:     state.recommendations[i],
                  on_play: () {/* preview playback via AudioAnalysisService */},
                  on_add:  () => vm.add_to_found_playlist(
                    state.recommendations[i],
                  ),
                ),
                childCount: state.recommendations.length,
              ),
            ),
          ),

        const SliverToBoxAdapter(child: SizedBox(height: 16)),

        // ── Artist Connection Atlas ───────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screen_h_padding,
            ),
            child: ArtistAtlasCanvas(
              taste:     state.taste,
              weights:   state.weights,
              trail:     vm.atlas_trail,
              is_online: state.is_online,
            ),
          ),
        ),

        // Bottom padding — clears tab bar
        SliverToBoxAdapter(
          child: SizedBox(
            height: MediaQuery.of(context).padding.bottom +
                AppDimensions.tab_bar_height + 20,
          ),
        ),
      ],
    );
  }
}
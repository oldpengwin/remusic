import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/router/app_router.dart';
import '../../shared/widgets/animated_bg.dart';
import '../../shared/widgets/remusic_logo.dart';
import '../../shared/widgets/remusic_button.dart';
import 'onboarding_view_model.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(onboarding_view_model_provider);

    // Once state loads, check if we should skip onboarding
    ref.listen(onboarding_view_model_provider, (_, next) {
      next.whenData((state) {
        if (state.should_skip) {
          context.go(AppRoutes.swipe);
        }
      });
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const AnimatedBg(),
          SafeArea(
            child: vm.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error:   (e, _) => _OnboardingContent(loading: false),
              data:    (state) => state.should_skip
                  ? const SizedBox.shrink() // routing handles nav
                  : const _OnboardingContent(loading: false),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingContent extends StatelessWidget {
  final bool loading;
  const _OnboardingContent({required this.loading});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
      ),
      child: Column(
        children: [
          // ── Hero section ─────────────────────────────────────────────────
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo mark
                const RemusicLogo(size: LogoSize.large),

                const SizedBox(height: 20),

                // App name
                Text(
                  AppStrings.app_name,
                  style: TextStyle(
                    fontFamily:  'Monomakh',
                    fontSize:    36,
                    fontWeight:  FontWeight.w500,
                    color:       AppColors.text1(context),
                    height:      1.2,
                  ),
                ),

                const SizedBox(height: 14),

                // Tagline
                Text(
                  'Rejuvenate your music palette.\nClean out the forgotten,\nrediscover what you love.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   17,
                    color:      AppColors.text2(context),
                    height:     1.6,
                  ),
                ),

                const SizedBox(height: 32),

                // Perks
                _PerkList(),
              ],
            ),
          ),

          // ── CTA section ───────────────────────────────────────────────────
          Column(
            children: [
              RemusicButton(
                label:   AppStrings.onboard_cta,
                on_tap:  loading ? null : () => context.push(AppRoutes.connect),
                loading: loading,
              ),

              const SizedBox(height: 14),

              Text(
                AppStrings.onboard_footer,
                style: TextStyle(
                  fontFamily: 'Monomakh',
                  fontSize:   13,
                  color:      AppColors.text4(context),
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: AppDimensions.screen_v_padding),
            ],
          ),
        ],
      ),
    );
  }
}

class _PerkList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final perks = [
      AppStrings.onboard_perk_1,
      AppStrings.onboard_perk_2,
      AppStrings.onboard_perk_3,
    ];

    return Container(
      constraints: const BoxConstraints(maxWidth: 310),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: perks.map((perk) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.check_rounded,
                  size:  18,
                  color: AppColors.keep_green(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  perk,
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   15,
                    color:      AppColors.text3(context),
                    height:     1.5,
                  ),
                ),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }
}
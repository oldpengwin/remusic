import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/motion/ui_moment.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/moments/moment_glyph.dart';
import '../../shared/widgets/remusic_button.dart';
import '../../shared/widgets/remusic_logo.dart';
import '../../shared/widgets/remusic_page.dart';
import 'onboarding_view_model.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(onboarding_view_model_provider);

    ref.listen(onboarding_view_model_provider, (_, next) {
      next.whenData((state) {
        if (state.should_skip) {
          context.go(AppRoutes.swipe);
        }
      });
    });

    return ReMusicPageScaffold(
      safeArea: false,
      child: vm.when(
        loading: () => const _OnboardingLoader(),
        error: (error, stack) => _OnboardingContent(
          notice: 'We could not check your saved connections. You can still start.',
        ),
        data: (state) => state.should_skip
            ? const SizedBox.shrink()
            : const _OnboardingContent(),
      ),
    );
  }
}

class _OnboardingLoader extends StatelessWidget {
  const _OnboardingLoader();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const RemusicLogo(size: LogoSize.medium),
            const SizedBox(height: AppSpacing.xl),
            MomentGlyph(
              moment: UiMoment.dotRing,
              size: 34,
              color: AppColors.accent(context),
              initialActive: true,
              loop: true,
              interactive: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingContent extends StatelessWidget {
  final String? notice;

  const _OnboardingContent({this.notice});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 380;
    final orbit = compact ? 148.0 : 182.0;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.screen_h_padding,
          AppSpacing.md,
          AppDimensions.screen_h_padding,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const RemusicLogo(size: LogoSize.small),
                const Spacer(),
                ReMusicPill(
                  label: 'Local-first',
                  icon: Icons.lock_outline_rounded,
                  color: AppColors.inkMuted(context),
                ),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: AppMotion.focal,
                      curve: AppMotion.enter,
                      builder: (context, t, child) => Opacity(
                        opacity: t,
                        child: Transform.translate(
                          offset: Offset(0, (1 - t) * 8),
                          child: child,
                        ),
                      ),
                      child: _Hero(orbit: orbit),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Clear the songs you\'ve outgrown.\nKeep the ones that still sound like you.',
                      style: AppTextStyles.h2(context),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'A one-song-at-a-time cleanse of your library, with an ear bath every ten decisions and discovery shaped by what you keep.',
                      style: AppTextStyles.body(context),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const _StepRail(),
                    if (notice != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        notice!,
                        style: AppTextStyles.body_small(context).copyWith(
                          color: AppColors.warning(context),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
            RemusicButton(
              label: 'Start the cleanse',
              leading_icon: Icons.arrow_forward_rounded,
              onTap: () => context.push(AppRoutes.connect),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                MomentGlyph(
                  moment: UiMoment.lock,
                  size: 20,
                  color: AppColors.inkMuted(context),
                  initialActive: true,
                  interactive: false,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '${AppDimensions.free_tier_limit} decisions free · no account · data stays on this device',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body_small(context).copyWith(
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final double orbit;

  const _Hero({required this.orbit});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          right: -40,
          top: -30,
          child: IgnorePointer(
            child: MomentGlyph(
              moment: UiMoment.orbitPair,
              size: orbit,
              color: AppColors.accent(context),
              initialActive: true,
              loop: true,
              interactive: false,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xxl, bottom: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const RemusicLogo(size: LogoSize.large),
              const SizedBox(height: AppSpacing.xl),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  'Give your\nlibrary a\nsecond life.',
                  style: AppTextStyles.display(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepRail extends StatelessWidget {
  const _StepRail();

  @override
  Widget build(BuildContext context) {
    final steps = [
      (
        UiMoment.switchToggle,
        'Connect once',
        'Spotify or Apple Music. Your library is read on this device.',
      ),
      (
        UiMoment.like,
        'Keep or clear',
        'Swipe right to keep the vibe. Swipe left to clear the noise.',
      ),
      (
        UiMoment.constellation,
        'Hear your taste',
        'A taste portrait and acoustic atlas grow from what you keep.',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.line(context)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Row(
                children: [
                  MomentGlyph(
                    moment: steps[i].$1,
                    size: 32,
                    color: AppColors.accent(context),
                    initialActive: steps[i].$1 == UiMoment.constellation,
                    loop: steps[i].$1 == UiMoment.constellation,
                    interactive: false,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(steps[i].$2, style: AppTextStyles.label(context)),
                        const SizedBox(height: 2),
                        Text(
                          steps[i].$3,
                          style: AppTextStyles.body_small(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (i < steps.length - 1)
              Divider(height: 1, color: AppColors.line(context)),
          ],
        ],
      ),
    );
  }
}

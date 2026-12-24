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
import '../../shared/widgets/remusic_responsive.dart';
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
      maxContentWidth: 1100,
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

    final topBar = Row(
      children: [
        const RemusicLogo(size: LogoSize.small),
        const Spacer(),
        ReMusicPill(
          label: 'Local-first',
          icon: Icons.lock_outline_rounded,
          color: AppColors.inkMuted(context),
        ),
      ],
    );

    final hero = TweenAnimationBuilder<double>(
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
    );

    final headline = Text(
      'Clear the songs you\'ve outgrown.\nKeep the ones that still sound like you.',
      style: AppTextStyles.h2(context),
    );

    final description = Text(
      'A one-song-at-a-time cleanse of your library, with an ear bath every ten decisions and discovery shaped by what you keep.',
      style: AppTextStyles.body(context),
    );

    final cta = RemusicButton(
      label: 'Start the cleanse',
      leading_icon: Icons.arrow_forward_rounded,
      onTap: () => context.push('${AppRoutes.connect}?from=onboarding'),
    );

    final footer = Row(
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
    );

    final noticeBlock = notice == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Text(
              notice!,
              style: AppTextStyles.body_small(context).copyWith(
                color: AppColors.warning(context),
              ),
            ),
          );

    Widget compactLayout() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          topBar,
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: AppSpacing.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  hero,
                  const SizedBox(height: AppSpacing.xl),
                  headline,
                  const SizedBox(height: AppSpacing.sm),
                  description,
                  const SizedBox(height: AppSpacing.xl),
                  const _StepRail(),
                  if (noticeBlock != null) noticeBlock,
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
          cta,
          const SizedBox(height: AppSpacing.sm),
          footer,
        ],
      );
    }

    Widget wideLayout() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          topBar,
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(top: AppSpacing.xxl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        hero,
                        const SizedBox(height: AppSpacing.xl),
                        headline,
                        const SizedBox(height: AppSpacing.sm),
                        description,
                        const SizedBox(height: AppSpacing.xl),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xxl),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(top: AppSpacing.xxl),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _StepRail(),
                              if (noticeBlock != null) noticeBlock,
                              const SizedBox(height: AppSpacing.xl),
                            ],
                          ),
                        ),
                      ),
                      cta,
                      const SizedBox(height: AppSpacing.sm),
                      footer,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.screen_h_padding,
          AppSpacing.md,
          AppDimensions.screen_h_padding,
          AppSpacing.lg,
        ),
        child: width >= AppBreakpoints.twoPane
            ? wideLayout()
            : compactLayout(),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final double orbit;

  const _Hero({required this.orbit});

  @override
  Widget build(BuildContext context) {
    // The logo sits at the centre of the orbit glyph, not beside it. The glyph
    // box is larger than the visible ring, so offset it by the difference of
    // the two sizes; the decoration then overhangs by 10px on every side
    // without changing the hero's layout height.
    const logo = AppDimensions.logo_large;
    final overhang = (orbit - logo) / 2;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -(orbit / 2 - logo / 2),
          top: AppSpacing.xxl - overhang,
          child: IgnorePointer(
            child: MomentGlyph(
              key: const ValueKey('onboarding-hero-orbit'),
              moment: UiMoment.orbitPair,
              size: orbit,
              color: AppColors.accent(context),
              initialActive: true,
              loop: true,
              duration: const Duration(seconds: 18),
              interactive: false,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xxl, bottom: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const RemusicLogo(
                key: ValueKey('onboarding-hero-logo'),
                size: LogoSize.large,
              ),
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

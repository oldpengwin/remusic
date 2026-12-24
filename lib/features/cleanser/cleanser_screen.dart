import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/motion/ui_moment.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_tokens.dart';
import '../../features/swipe/swipe_view_model.dart';
import '../../shared/widgets/moments/moment_glyph.dart';
import '../../shared/widgets/remusic_button.dart';
import '../../shared/widgets/remusic_page.dart';
import 'cleanser_view_model.dart';
import 'widgets/countdown_display.dart';
import '../../shared/widgets/waveform_animation.dart';

class CleanserScreen extends ConsumerStatefulWidget {
  const CleanserScreen({super.key});

  @override
  ConsumerState<CleanserScreen> createState() => _CleanserScreenState();
}

class _CleanserScreenState extends ConsumerState<CleanserScreen> {
  bool _completionHandled = false;
  late final CleanserViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = ref.read(cleanser_view_model_provider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    var isOffline = false;
    try {
      final connectivity = await Connectivity().checkConnectivity();
      isOffline = connectivity.contains(ConnectivityResult.none);
    } catch (error, stack) {
      debugPrint('[cleanser] connectivity check failed: $error\n$stack');
    }
    final swipeState = ref.read(swipe_view_model_provider).valueOrNull;
    await ref.read(cleanser_view_model_provider.notifier).init(
          is_offline: isOffline,
          vibration_enabled: swipeState?.vibration_enabled ?? true,
        );
  }

  Future<void> _markCleanserComplete() async {
    if (_completionHandled) return;
    _completionHandled = true;
    await ref
        .read(swipe_view_model_provider.notifier)
        .on_cleanser_complete();
  }

  @override
  void dispose() {
    _vm.reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cleanser_view_model_provider);
    final vm = ref.read(cleanser_view_model_provider.notifier);

    ref.listen(cleanser_view_model_provider, (_, next) {
      if (next.phase == CleanserPhase.complete) {
        _markCleanserComplete();
      }
    });

    return ReMusicPageScaffold(
      maxContentWidth: 560,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.screen_h_padding,
                AppSpacing.xs,
                AppDimensions.screen_h_padding,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Text('Ear bath', style: AppTextStyles.section_label(context)),
                  const Spacer(),
                  RemusicIconButton(
                    icon: Icons.close_rounded,
                    semantic_label: 'Close the ear bath',
                    filled: true,
                    onTap: () {
                      vm.reset();
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.swipe);
                      }
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.screen_h_padding,
                  AppSpacing.lg,
                  AppDimensions.screen_h_padding,
                  AppSpacing.xxl,
                ),
                child: Column(
                  children: [
                    Text('Let your ears reset.', style: AppTextStyles.h1(context), textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.xs),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 330),
                      child: Text(
                        'Ten decisions are enough for now. One minute of warm static and soft tones breaks the pattern before you continue.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body(context),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AnimatedSwitcher(
                      duration: AppMotion.emphasized,
                      switchInCurve: AppMotion.enter,
                      child: _buildPhase(context, state, vm),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'The ear bath is a palette cleanser, not a punishment.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body_small(context).copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhase(BuildContext context, CleanserState state, CleanserViewModel vm) {
    switch (state.phase) {
      case CleanserPhase.options:
        return _OptionsPhase(
          key: const ValueKey('options'),
          state: state,
          onPlay: vm.start_cleanser,
          onAd: vm.request_ad,
        );
      case CleanserPhase.playing:
        return _PlayingPhase(
          key: const ValueKey('playing'),
          seconds: state.seconds_remaining,
        );
      case CleanserPhase.ad_loading:
        return const _AdLoadingPhase(key: ValueKey('ad-loading'));
      case CleanserPhase.complete:
        return _CompletePhase(
          key: const ValueKey('complete'),
          onDone: () {
            vm.reset();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.swipe);
            }
          },
        );
    }
  }
}

class _OptionsPhase extends StatelessWidget {
  final CleanserState state;
  final VoidCallback onPlay;
  final Future<bool> Function() onAd;

  const _OptionsPhase({
    super.key,
    required this.state,
    required this.onPlay,
    required this.onAd,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MomentGlyph(
          moment: UiMoment.orbitPair,
          size: 164,
          color: AppColors.accent(context),
          initialActive: true,
          loop: true,
          duration: const Duration(seconds: 16),
          interactive: false,
        ),
        const SizedBox(height: AppSpacing.lg),
        RemusicButton(
          label: 'Play the ear bath · 60 sec',
          leading_icon: Icons.graphic_eq_rounded,
          onTap: onPlay,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Warm static and soft tones, stored on this device.',
          textAlign: TextAlign.center,
          style: AppTextStyles.body_small(context),
        ),
        const SizedBox(height: AppSpacing.md),
        if (state.is_offline)
          _Notice(
            icon: Icons.wifi_off_rounded,
            text: 'You’re offline. The ear bath will still play from this device.',
          )
        else if (state.can_watch_ad)
          Column(
            children: [
              _OrDivider(),
              const SizedBox(height: AppSpacing.md),
              RemusicButton(
                label: 'Watch a short ad instead',
                leading_icon: Icons.play_circle_outline_rounded,
                variant: ButtonVariant.secondary,
                onTap: onAd,
              ),
            ],
          )
        else
          _Notice(
            icon: Icons.info_outline_rounded,
            text: 'A skip ad isn’t available right now. The ear bath is ready.',
          ),
      ],
    );
  }
}

class _PlayingPhase extends StatelessWidget {
  final int seconds;

  const _PlayingPhase({super.key, required this.seconds});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MomentGlyph(
          moment: UiMoment.twistLines,
          size: 174,
          color: AppColors.accent(context),
          initialActive: true,
          loop: true,
          duration: const Duration(seconds: 10),
          interactive: false,
        ),
        const SizedBox(height: AppSpacing.md),
        WaveformAnimation(is_playing: true),
        const SizedBox(height: AppSpacing.lg),
        CountdownDisplay(seconds: seconds),
        const SizedBox(height: AppSpacing.sm),
        Text('Resetting your musical palette…', style: AppTextStyles.body_small(context)),
      ],
    );
  }
}

class _AdLoadingPhase extends StatelessWidget {
  const _AdLoadingPhase({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MomentGlyph(
          moment: UiMoment.dotRing,
          size: 48,
          color: AppColors.accent(context),
          initialActive: true,
          loop: true,
          interactive: false,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Opening a short ad…', style: AppTextStyles.body_small(context)),
      ],
    );
  }
}

class _CompletePhase extends StatelessWidget {
  final VoidCallback onDone;

  const _CompletePhase({super.key, required this.onDone});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MomentGlyph(
          moment: UiMoment.starTrace,
          size: 92,
          color: AppColors.accent(context),
          initialActive: true,
          interactive: false,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Ear bath complete.', style: AppTextStyles.h2(context)),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'The next ten decisions start with a cleaner palette.',
          textAlign: TextAlign.center,
          style: AppTextStyles.body_small(context),
        ),
        const SizedBox(height: AppSpacing.lg),
        RemusicButton(
          label: 'Back to Clear',
          leading_icon: Icons.auto_awesome_rounded,
          onTap: onDone,
        ),
      ],
    );
  }
}

class _OrDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: AppColors.line(context), thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text('or', style: AppTextStyles.label_small(context)),
        ),
        Expanded(child: Divider(color: AppColors.line(context), thickness: 1)),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Notice({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.inkMuted(context)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(text, style: AppTextStyles.body_small(context)),
          ),
        ],
      ),
    );
  }
}

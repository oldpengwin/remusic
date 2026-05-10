import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_strings.dart';
import '../../features/swipe/swipe_view_model.dart';
import '../../shared/widgets/animated_bg.dart';
import '../../shared/widgets/remusic_logo.dart';
import '../../shared/widgets/remusic_button.dart';
import 'cleanser_view_model.dart';
import 'widgets/waveform_animation.dart';
import 'widgets/countdown_display.dart';

class CleanserScreen extends ConsumerStatefulWidget {
  const CleanserScreen({super.key});

  @override
  ConsumerState<CleanserScreen> createState() => _CleanserScreenState();
}

class _CleanserScreenState extends ConsumerState<CleanserScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final connectivity = await Connectivity().checkConnectivity();
    final is_offline   = connectivity.contains(ConnectivityResult.none);

    // Read vibration setting from swipe view model session state
    final swipe_state  = ref.read(swipe_view_model_provider).valueOrNull;
    final vibration_on = swipe_state?.vibration_enabled ?? true;

    await ref.read(cleanser_view_model_provider.notifier).init(
      is_offline:        is_offline,
      vibration_enabled: vibration_on,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cleanser_view_model_provider);
    final vm    = ref.read(cleanser_view_model_provider.notifier);

    // Navigate back to swipe when complete
    ref.listen(cleanser_view_model_provider, (_, next) {
      if (next.phase == CleanserPhase.complete) {
        _on_complete();
      }
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const AnimatedBg(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screen_h_padding,
                  vertical:   40,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo
                    const RemusicLogo(size: LogoSize.mini),

                    const SizedBox(height: 24),

                    // Title
                    Text(
                      AppStrings.cleanser_title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily:  'Monomakh',
                        fontSize:    26,
                        fontWeight:  FontWeight.w500,
                        color:       AppColors.text1(context),
                        height:      1.3,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Body
                    Text(
                      AppStrings.cleanser_body,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Monomakh',
                        fontSize:   15,
                        color:      AppColors.text3(context),
                        height:     1.6,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Phase-specific content
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _build_phase(context, state, vm),
                    ),

                    const SizedBox(height: 24),

                    // Footer
                    Text(
                      AppStrings.cleanser_footer,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Monomakh',
                        fontSize:   13,
                        color:      AppColors.text4(context),
                        height:     1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _build_phase(
    BuildContext     context,
    CleanserState    state,
    CleanserViewModel vm,
  ) {
    switch (state.phase) {
      case CleanserPhase.options:
        return _OptionsPhase(
          state: state,
          on_play: () => vm.start_cleanser(),
          on_ad:   () => vm.request_ad(),
        );

      case CleanserPhase.playing:
        return _PlayingPhase(
          seconds: state.seconds_remaining,
        );

      case CleanserPhase.ad_loading:
        return _AdLoadingPhase();

      case CleanserPhase.complete:
        return const SizedBox.shrink();
    }
  }

  Future<void> _on_complete() async {
    // Notify swipe view model that cleanser is done
    await ref.read(swipe_view_model_provider.notifier).on_cleanser_complete();

    if (mounted) {
      ref.read(cleanser_view_model_provider.notifier).reset();
      context.pop(); // return to swipe screen
    }
  }
}

// ── Options phase ─────────────────────────────────────────────────────────────

class _OptionsPhase extends StatelessWidget {
  final CleanserState    state;
  final VoidCallback     on_play;
  final VoidCallback     on_ad;

  const _OptionsPhase({
    required this.state,
    required this.on_play,
    required this.on_ad,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('options'),
      children: [
        // Play ambient button
        RemusicButton(
          label:        AppStrings.cleanser_play_btn,
          leading_icon: Icons.volume_up_rounded,
          on_tap:       on_play,
        ),

        const SizedBox(height: 12),

        Text(
          AppStrings.cleanser_play_sub,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Monomakh',
            fontSize:   13,
            color:      AppColors.text4(context),
          ),
        ),

        // Ad option or offline notice
        if (state.is_offline) ...[
          const SizedBox(height: 16),
          _OfflineNotice(),
        ] else ...[
          const SizedBox(height: 16),
          _OrDivider(),
          const SizedBox(height: 16),
          RemusicButton(
            label:        AppStrings.cleanser_ad_btn,
            leading_icon: Icons.play_circle_outline_rounded,
            variant:      ButtonVariant.secondary,
            on_tap:       on_ad,
          ),
        ],
      ],
    );
  }
}

// ── Playing phase ─────────────────────────────────────────────────────────────

class _PlayingPhase extends StatelessWidget {
  final int seconds;
  const _PlayingPhase({required this.seconds});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('playing'),
      children: [
        // Pulsing icon with rings
        _CleanserAnim(),

        const SizedBox(height: 20),

        // Waveform
        WaveformAnimation(is_playing: true),

        const SizedBox(height: 20),

        // Countdown
        CountdownDisplay(seconds: seconds),

        const SizedBox(height: 12),

        Text(
          AppStrings.cleanser_playing,
          style: TextStyle(
            fontFamily: 'Monomakh',
            fontSize:   14,
            color:      AppColors.text4(context),
          ),
        ),
      ],
    );
  }
}

// ── Ad loading phase ──────────────────────────────────────────────────────────

class _AdLoadingPhase extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('ad_loading'),
      children: [
        CircularProgressIndicator(color: AppColors.accent(context)),
        const SizedBox(height: 16),
        Text(
          'Loading ad…',
          style: TextStyle(
            fontFamily: 'Monomakh',
            fontSize:   14,
            color:      AppColors.text4(context),
          ),
        ),
      ],
    );
  }
}

// ── Supporting widgets ────────────────────────────────────────────────────────

class _CleanserAnim extends StatefulWidget {
  @override
  State<_CleanserAnim> createState() => _CleanserAnimState();
}

class _CleanserAnimState extends State<_CleanserAnim>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync:    this,
    duration: const Duration(milliseconds: 2000),
  )..repeat();

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width:  AppDimensions.cleanser_anim_size,
      height: AppDimensions.cleanser_anim_size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pulsing rings
          ...[0.0, 0.75].map((delay) => AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) {
              final t       = ((_ctrl.value - delay) % 1.0).clamp(0.0, 1.0);
              final size    = AppDimensions.cleanser_anim_size +
                  t * (AppDimensions.cleanser_anim_size * 0.75);
              final opacity = (1.0 - t) * 0.8;
              return Container(
                width:  size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.accent(context).withOpacity(opacity),
                    width: 2.5,
                  ),
                ),
              );
            },
          )),

          // Centre icon
          Container(
            width:  AppDimensions.cleanser_anim_size,
            height: AppDimensions.cleanser_anim_size,
            decoration: BoxDecoration(
              color: AppColors.card_dark_bg(context),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.volume_up_rounded,
              size:  40,
              color: AppColors.accent(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color:     AppColors.border(context),
            thickness: 0.5,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            AppStrings.cleanser_or,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   13,
              color:      AppColors.text4(context),
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color:     AppColors.border(context),
            thickness: 0.5,
          ),
        ),
      ],
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color:        AppColors.input_bg(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off_rounded,
              size: 16, color: AppColors.text3(context)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              AppStrings.cleanser_offline,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Monomakh',
                fontSize:   13,
                color:      AppColors.text3(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/router/app_router.dart';
import '../../shared/widgets/remusic_logo.dart';
import '../../shared/widgets/remusic_button.dart';
import '../../shared/widgets/toast_overlay.dart';
import 'swipe_view_model.dart';
import 'widgets/swipe_card_stack.dart';
import 'widgets/decision_counter.dart';
import 'widgets/action_buttons.dart';
import 'widgets/edge_glow_overlay.dart';

class SwipeScreen extends ConsumerStatefulWidget {
  const SwipeScreen({super.key});

  @override
  ConsumerState<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends ConsumerState<SwipeScreen> {
  final _toast_ctrl  = ToastOverlayController();
  final _card_key = GlobalKey<SwipeCardStackState>();
  double _drag_x     = 0.0;
  bool   _is_playing = false;

  @override
  Widget build(BuildContext context) {
    final vm_state = ref.watch(swipe_view_model_provider);

    // React to toast state changes
    ref.listen(swipe_view_model_provider, (_, next) {
      next.whenData((s) {
        if (s.toast != null) {
          _toast_ctrl.show(s.toast!.message);
        } else {
          _toast_ctrl.hide();
        }
      });
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: vm_state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:   (e, _) => Center(
          child: Text('Error loading library: $e',
              style: TextStyle(
                fontFamily: 'Monomakh',
                color: AppColors.text1(context),
              )),
        ),
        data: (state) => _build_content(context, state),
      ),
    );
  }

  Widget _build_content(BuildContext context, SwipeState state) {
    final vm = ref.read(swipe_view_model_provider.notifier);

    return Stack(
      children: [
        // ── Edge glow ──────────────────────────────────────────────────────
        EdgeGlowOverlay(drag_x: _drag_x),

        // ── Main layout ────────────────────────────────────────────────────
        SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header
              _SwipeHeader(
                on_stats:    () => context.push(AppRoutes.stats),
                on_settings: () => context.push(AppRoutes.settings),
              ),

              const SizedBox(height: 4),

              // Decision counter
              DecisionCounter(session: state.session),

              const SizedBox(height: 8),

              // Card stage
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.screen_h_padding,
                    ),
                    child: state.stack_exhausted
                        ? _ExhaustedState()
                        : state.current_song == null
                            ? const CircularProgressIndicator()
                            : SwipeCardStack(
                                key:               _card_key,
                                song:              state.current_song,
                                is_playing:        _is_playing,
                                on_play_tap:        () { _on_play_tap(vm); },
                                on_delete:          () { _on_delete(vm); },
                                on_keep:            () { _on_keep(vm); },
                                on_drag_update:    (dx) => setState(() => _drag_x = dx),
                                vibration_enabled: state.vibration_enabled,
                              ),
                  ),
                ),
              ),

              // Action buttons
              if (!state.stack_exhausted && state.current_song != null)
                ActionButtons(
                  on_delete: () => _card_key.currentState?.trigger_delete(),
                  on_keep:   () => _card_key.currentState?.trigger_keep(),
                ),
            ],
          ),
        ),

        // ── Toast ──────────────────────────────────────────────────────────
        ToastOverlay(controller: _toast_ctrl),
      ],
    );
  }

  // ── Action handlers ───────────────────────────────────────────────────────

  Future<void> _on_delete(SwipeViewModel vm) async {
    setState(() { _drag_x = 0; _is_playing = false; });
    final result = await vm.on_delete();
    _handle_result(result);
  }

  Future<void> _on_keep(SwipeViewModel vm) async {
    setState(() { _drag_x = 0; _is_playing = false; });
    final result = await vm.on_keep();
    _handle_result(result);
  }

  void _handle_result(SwipeResult result) {
    if (!mounted) return;
    switch (result) {
      case SwipeResult.cleanser:
        context.push(AppRoutes.cleanser);
        break;
      case SwipeResult.paywall:
        context.push(AppRoutes.payment);
        break;
      case SwipeResult.none:
      case SwipeResult.no_song:
        break;
    }
  }

  Future<void> _on_play_tap(SwipeViewModel vm) async {
    final now_playing = await vm.toggle_preview();
    if (mounted) setState(() => _is_playing = now_playing);
  }

  // Wrapper to pass vm into callback
  void _on_play_tap_wrapper() {
    final vm = ref.read(swipe_view_model_provider.notifier);
    _on_play_tap(vm);
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _SwipeHeader extends StatelessWidget {
  final VoidCallback on_stats;
  final VoidCallback on_settings;

  const _SwipeHeader({
    required this.on_stats,
    required this.on_settings,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
        vertical:   12,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const RemusicLogo(size: LogoSize.small, show_wordmark: true),
          Row(
            children: [
              RemusicIconButton(
                icon:             Icons.bar_chart_rounded,
                on_tap:           on_stats,
                semantics_label:  'View your stats',
              ),
              const SizedBox(width: 10),
              RemusicIconButton(
                icon:             Icons.tune_rounded,
                on_tap:           on_settings,
                semantics_label:  'Open settings',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Exhausted state ───────────────────────────────────────────────────────────

class _ExhaustedState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.check_circle_rounded,
          size:  72,
          color: AppColors.keep_green(context),
        ),
        const SizedBox(height: 20),
        Text(
          'All caught up!',
          style: TextStyle(
            fontFamily:  'Monomakh',
            fontSize:    26,
            fontWeight:  FontWeight.w500,
            color:       AppColors.text1(context),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Your library is clean for now.\nNew songs will appear as you save them.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Monomakh',
            fontSize:   15,
            color:      AppColors.text3(context),
            height:     1.6,
          ),
        ),
      ],
    );
  }
}
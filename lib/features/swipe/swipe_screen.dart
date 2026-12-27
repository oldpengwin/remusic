import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/motion/ui_moment.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/models/song_model.dart';
import '../../domain/services/audio_analysis_service.dart';
import '../../domain/services/library_sync_service.dart';
import '../../shared/widgets/moments/moment_glyph.dart';
import '../../shared/widgets/remusic_button.dart';
import '../../shared/widgets/remusic_logo.dart';
import '../../shared/widgets/remusic_responsive.dart';
import '../../shared/widgets/tab_bar_widget.dart';
import '../../shared/widgets/toast_overlay.dart';
import 'swipe_view_model.dart';
import 'widgets/action_buttons.dart';
import 'widgets/decision_counter.dart';
import 'widgets/edge_glow_overlay.dart';
import 'widgets/swipe_card_stack.dart';

class SwipeScreen extends ConsumerStatefulWidget {
  const SwipeScreen({super.key});

  @override
  ConsumerState<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends ConsumerState<SwipeScreen>
    with WidgetsBindingObserver {
  final _toast_ctrl = ToastOverlayController();
  final _card_key = GlobalKey<SwipeCardStackState>();
  double _drag_x = 0.0;

  bool _tickers_enabled = true;
  SwipeViewModel? _vm;
  String? _seen_song_key;
  String? _autoplay_pending_key;
  String? _autoplay_attempted_key;
  String? _manual_pause_key;
  Timer? _autoplay_timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Flutter's TickerMode is the authority on whether this route is visible:
    // it drops when Settings/Payment is pushed over the shell and when the app
    // is covered. Audio follows it, so the sleeve never narrates a hidden page.
    final enabled = TickerMode.valuesOf(context).enabled;
    if (enabled == _tickers_enabled) return;
    _tickers_enabled = enabled;
    if (enabled) {
      unawaited(_resume_visibly());
    } else {
      _pause_visibly();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        _pause_visibly();
      case AppLifecycleState.resumed:
        if (_tickers_enabled) unawaited(_resume_visibly());
      case AppLifecycleState.hidden:
        break;
    }
  }

  @override
  void dispose() {
    _autoplay_timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    final vm = _vm;
    if (vm != null) unawaited(vm.stop_preview());
    super.dispose();
  }

  void _pause_visibly() {
    _autoplay_timer?.cancel();
    _autoplay_pending_key = null;
    // Clear the attempt so the same sleeve can autoplay again when it reappears.
    _autoplay_attempted_key = null;
    final vm = _vm;
    if (vm != null) unawaited(vm.stop_preview());
  }

  Future<void> _resume_visibly() async {
    if (!mounted) return;
    await ref.read(swipe_view_model_provider.notifier).refresh_autoplay_setting();
    if (!mounted) return;
    _sync_autoplay();
  }

  void _sync_autoplay() {
    if (!mounted || !_tickers_enabled) return;
    final state = ref.read(swipe_view_model_provider).valueOrNull;
    final song = state?.current_song;
    if (state == null || song == null) return;
    if (state.session.free_tier_exhausted || state.stack_exhausted) return;

    final card_key = song.spotify_id;
    if (_seen_song_key != card_key) {
      _seen_song_key = card_key;
      _autoplay_timer?.cancel();
      _autoplay_pending_key = null;
      _autoplay_attempted_key = null;
      _manual_pause_key = null;
    }
    if (!state.autoplay_enabled) return;
    if (_manual_pause_key == card_key) return;
    if (_autoplay_attempted_key == card_key) return;
    if (_autoplay_pending_key == card_key) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;

    _autoplay_pending_key = card_key;
    _autoplay_timer = Timer(const Duration(milliseconds: 250), () {
      _autoplay_pending_key = null;
      if (!mounted || !_tickers_enabled) return;
      final latest = ref.read(swipe_view_model_provider).valueOrNull;
      final latest_song = latest?.current_song;
      if (latest == null || latest_song == null) return;
      if (latest_song.spotify_id != card_key) return;
      if (!latest.autoplay_enabled) return;
      if (_manual_pause_key == card_key) return;
      if (latest.session.free_tier_exhausted || latest.stack_exhausted) return;
      if (ModalRoute.of(context)?.isCurrent == false) return;
      final lifecycle_now = WidgetsBinding.instance.lifecycleState;
      if (lifecycle_now != null &&
          lifecycle_now != AppLifecycleState.resumed) {
        return;
      }
      _autoplay_attempted_key = card_key;
      unawaited(_start_autoplay(card_key));
    });
  }

  /// A cold MusicKit/network stack can reject the very first source; the rest
  /// of the session then works. Retry that first attempt a bounded number of
  /// times so the entry card starts itself like every later card.
  Future<void> _start_autoplay(String card_key, {int attempt = 0}) async {
    if (!mounted || !_tickers_enabled) return;
    final latest = ref.read(swipe_view_model_provider).valueOrNull;
    final latest_song = latest?.current_song;
    if (latest == null || latest_song == null) return;
    if (latest_song.spotify_id != card_key) return;
    if (!latest.autoplay_enabled) return;
    if (_manual_pause_key == card_key) return;
    if (latest.session.free_tier_exhausted || latest.stack_exhausted) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;

    final started =
        await ref.read(swipe_view_model_provider.notifier).start_preview();
    if (started || !mounted || !_tickers_enabled) return;
    if (attempt >= 2) return;
    if (_seen_song_key != card_key) return;
    _autoplay_pending_key = card_key;
    _autoplay_timer?.cancel();
    _autoplay_timer = Timer(
      Duration(milliseconds: attempt == 0 ? 800 : 1500),
      () {
        _autoplay_pending_key = null;
        if (!mounted || !_tickers_enabled) return;
        if (_seen_song_key != card_key) return;
        unawaited(_start_autoplay(card_key, attempt: attempt + 1));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm_state = ref.watch(swipe_view_model_provider);

    ref.listen(swipe_view_model_provider, (_, next) {
      next.whenData((s) {
        if (s.toast != null) {
          _toast_ctrl.show(s.toast!.message);
        } else {
          _toast_ctrl.hide();
        }
        _sync_autoplay();
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync_autoplay());

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: vm_state.when(
        loading: () => const _SwipeLoader(),
        error: (error, stack) => _SwipeError(
          onRetry: () => ref.invalidate(swipe_view_model_provider),
        ),
        data: (state) => _buildContent(context, state),
      ),
    );
  }

  Widget _buildContent(BuildContext context, SwipeState state) {
    final vm = ref.read(swipe_view_model_provider.notifier);
    _vm = vm;
    final gated = state.session.free_tier_exhausted;
    final hasCard = !gated && !state.stack_exhausted && state.current_song != null;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final actions = hasCard
        ? ActionButtons(
            on_delete: () => _card_key.currentState?.trigger_delete(),
            on_keep: () => _card_key.currentState?.trigger_keep(),
          )
        : null;

    return Stack(
      children: [
        EdgeGlowOverlay(drag_x: _drag_x),
        AppContentWidth(
          maxWidth: 1100,
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= AppBreakpoints.twoPane;
                final cardStage = _buildCardStage(context, state, vm, gated);
                if (!wide) {
                  return Column(
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: AppSpacing.xs),
                      DecisionCounter(session: state.session),
                      Expanded(child: cardStage),
                      if (actions != null)
                        actions
                      else
                        SizedBox(height: bottomInset + 70),
                    ],
                  );
                }

                return Column(
                  children: [
                    _buildHeader(context),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                bottom: bottomInset + kTabBarSpace - 8,
                              ),
                              child: cardStage,
                            ),
                          ),
                          SizedBox(
                            width: 380,
                            child: Column(
                              children: [
                                DecisionCounter(session: state.session),
                                const Spacer(),
                                if (actions != null)
                                  actions
                                else
                                  const SizedBox(height: 1),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        ToastOverlay(controller: _toast_ctrl),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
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
                Text('Clear', style: AppTextStyles.h2(context)),
                Text(
                  'Forgotten songs first',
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
    );
  }

  Widget _buildCardStage(
    BuildContext context,
    SwipeState state,
    SwipeViewModel vm,
    bool gated,
  ) {
    if (gated) {
      return _PaywallGate(
        onUnlock: () => context.push(AppRoutes.payment),
      );
    }
    if (state.stack_exhausted) {
      // The first sync is still filling the stack. Do not tell a new user their
      // library is empty while the first account pages are on their way.
      final syncing = ref.watch(library_sync_activity_provider) > 0;
      if (syncing) return const _SwipeLoader();
      return _ExhaustedState(
        onDiscover: () => context.go(AppRoutes.discover),
        onRefresh: () => ref.invalidate(swipe_view_model_provider),
      );
    }
    if (state.current_song == null) return const _SwipeLoader();

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: SizedBox(
            width: 340,
            height: 500,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Transform.translate(
                    offset: const Offset(0, 12),
                    child: Transform.scale(
                      scale: 0.96,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceAlt(context),
                          borderRadius: BorderRadius.circular(
                            AppDimensions.card_border_r,
                          ),
                          border: Border.all(
                            color: AppColors.line(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: vm.active_preview_key,
                  builder: (context, active_key, _) {
                    final song = state.current_song;
                    final is_playing = song != null &&
                        active_key == SwipeViewModel.preview_source_key_for(song);
                    return SwipeCardStack(
                      key: _card_key,
                      song: song,
                      is_playing: is_playing,
                      on_play_tap: () => _onPlayTap(vm, song),
                      on_delete: () => _onDelete(vm),
                      on_keep: () => _onKeep(vm),
                      on_drag_update: (dx) => setState(() => _drag_x = dx),
                      vibration_enabled: state.vibration_enabled,
                      playback: AudioAnalysisService.instance.playback_progress,
                      on_seek: (position) => unawaited(
                        AudioAnalysisService.instance.seek_to(position),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onDelete(SwipeViewModel vm) async {
    _autoplay_timer?.cancel();
    _autoplay_pending_key = null;
    setState(() => _drag_x = 0);
    final result = await vm.on_delete();
    _handleResult(result);
  }

  Future<void> _onKeep(SwipeViewModel vm) async {
    _autoplay_timer?.cancel();
    _autoplay_pending_key = null;
    setState(() => _drag_x = 0);
    final result = await vm.on_keep();
    _handleResult(result);
  }

  void _handleResult(SwipeResult result) {
    if (!mounted) return;
    switch (result) {
      case SwipeResult.cleanser:
        context.push(AppRoutes.cleanser);
      case SwipeResult.paywall:
        context.push(AppRoutes.payment);
      case SwipeResult.none:
      case SwipeResult.no_song:
        break;
    }
  }

  Future<void> _onPlayTap(SwipeViewModel vm, SongModel? song) async {
    _autoplay_timer?.cancel();
    _autoplay_pending_key = null;
    final card_key = song?.spotify_id;
    final was_playing = vm.is_preview_playing;
    final now_playing = await vm.toggle_preview();
    if (!mounted || card_key == null) return;
    _autoplay_attempted_key = card_key;
    if (now_playing) {
      _manual_pause_key = null;
    } else if (was_playing) {
      _manual_pause_key = card_key;
    }
  }
}

class _SwipeLoader extends StatelessWidget {
  const _SwipeLoader();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MomentGlyph(
            moment: UiMoment.dotRing,
            size: 40,
            color: AppColors.accent(context),
            initialActive: true,
            loop: true,
            interactive: false,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Shuffling your forgotten songs…', style: AppTextStyles.body_small(context)),
        ],
      ),
    );
  }
}

class _SwipeError extends StatelessWidget {
  final VoidCallback onRetry;

  const _SwipeError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 42,
                color: AppColors.inkMuted(context),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('We couldn’t open your library.', style: AppTextStyles.h3(context)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Your data is still on this device. Try loading the stack again.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body_small(context),
              ),
              const SizedBox(height: AppSpacing.lg),
              RemusicButton(
                label: 'Try again',
                variant: ButtonVariant.secondary,
                onTap: onRetry,
                expand: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaywallGate extends StatelessWidget {
  final VoidCallback onUnlock;

  const _PaywallGate({required this.onUnlock});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MomentGlyph(
              moment: UiMoment.lock,
              size: 82,
              color: AppColors.accent(context),
              initialActive: true,
              interactive: false,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Three hundred decisions.', style: AppTextStyles.h2(context), textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'You’ve cleared ${AppDimensions.free_tier_limit} songs from the queue. Unlock unlimited decisions once and keep going — no subscription.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body(context),
            ),
            const SizedBox(height: AppSpacing.xl),
            RemusicButton(
              label: 'Unlock unlimited · £5.99 once',
              leading_icon: Icons.lock_open_rounded,
              onTap: onUnlock,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your existing decisions stay free and on this device.',
              style: AppTextStyles.body_small(context),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ExhaustedState extends StatelessWidget {
  final VoidCallback onDiscover;
  final VoidCallback onRefresh;

  const _ExhaustedState({
    required this.onDiscover,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MomentGlyph(
              moment: UiMoment.starTrace,
              size: 76,
              color: accent,
              initialActive: true,
              interactive: false,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'All caught up',
              style: AppTextStyles.h2(context),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Nothing is waiting to be cleared. New saves will appear here as your library changes.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body(context),
            ),
            const SizedBox(height: AppSpacing.xl),
            RemusicButton(
              label: 'Open Discover',
              leading_icon: Icons.explore_rounded,
              onTap: onDiscover,
            ),
            const SizedBox(height: AppSpacing.xs),
            RemusicButton(
              label: 'Check my library again',
              leading_icon: Icons.refresh_rounded,
              variant: ButtonVariant.ghost,
              onTap: onRefresh,
            ),
          ],
        ),
      ),
    );
  }
}

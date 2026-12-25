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
import '../../shared/widgets/moments/moment_glyph.dart';
import '../../shared/widgets/oauth_sheet.dart';
import '../../shared/widgets/remusic_button.dart';
import '../../shared/widgets/remusic_page.dart';
import 'connect_view_model.dart';
import 'widgets/lastfm_setup_flow.dart';
import 'widgets/service_button.dart';

class ConnectScreen extends ConsumerStatefulWidget {
  /// True when this screen was opened from onboarding. A completed first sync
  /// then opens Clear directly instead of asking for another tap.
  final bool autoStart;

  const ConnectScreen({super.key, this.autoStart = false});

  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends ConsumerState<ConnectScreen> {
  OAuthService? _pending_oauth;
  bool _lastfm_expanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref.read(connect_view_model_provider.notifier).refresh_connections(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(connect_view_model_provider);
    final vm = ref.read(connect_view_model_provider.notifier);

    ref.listen(connect_view_model_provider, (prev, next) {
      if (next.error != null && next.error != prev?.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error!)),
        );
        vm.clear_error();
      }
      if (widget.autoStart &&
          (prev?.syncing ?? false) &&
          next.can_continue &&
          ((prev?.cached_songs ?? 0) == 0 && next.cached_songs > 0 ||
              !next.syncing)) {
        context.go(AppRoutes.swipe);
      }
    });

    final canContinue = state.can_continue;
    final accent = AppColors.accent(context);

    return ReMusicPageScaffold(
      maxContentWidth: 760,
      child: Stack(
        children: [
          Column(
            children: [
              ReMusicHeader(
                title: 'Bring your library in',
                subtitle: 'One service is enough to begin.',
                onBack: () => context.pop(),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.screen_h_padding,
                    AppSpacing.sm,
                    AppDimensions.screen_h_padding,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          MomentGlyph(
                            moment: UiMoment.lock,
                            size: 30,
                            color: accent,
                            initialActive: true,
                            interactive: false,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              'ReMusic reads your library on this device and only changes a track when you swipe to clear it.',
                              style: AppTextStyles.body_small(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final spotify = ServiceButton(
                            icon: const Icon(
                              Icons.queue_music_rounded,
                              size: 22,
                              color: Color(0xFF1DB954),
                            ),
                            name: 'Spotify',
                            subtitle: 'Saved songs, playlist write access',
                            connected: state.spotify_connected,
                            loading: state.spotify_loading,
                            on_tap: state.spotify_connected ||
                                    state.spotify_loading
                                ? null
                                : () => setState(
                                      () => _pending_oauth =
                                          OAuthService.spotify,
                                    ),
                          );
                          final apple = ServiceButton(
                            icon: Icon(
                              Icons.apple_rounded,
                              size: 24,
                              color: AppColors.ink(context),
                            ),
                            name: 'Apple Music',
                            subtitle: 'Your MusicKit library and playlists',
                            connected: state.apple_connected,
                            loading: state.apple_loading,
                            on_tap: state.apple_connected ||
                                    state.apple_loading
                                ? null
                                : vm.connect_apple,
                          );
                          final lastfm = ServiceButton(
                            icon: const Icon(
                              Icons.radio_rounded,
                              size: 22,
                              color: Color(0xFFD51007),
                            ),
                            name: 'Last.fm',
                            subtitle: state.lastfm_connected
                                ? (state.lastfm_username == null
                                    ? 'Connected for discovery'
                                    : 'Linked as @${state.lastfm_username}')
                                : 'Discovery and scrobble context (optional)',
                            connected: state.lastfm_connected,
                            on_tap: state.lastfm_connected
                                ? null
                                : () => setState(
                                      () =>
                                          _lastfm_expanded = !_lastfm_expanded,
                                    ),
                          );
                          return Column(
                            children: [
                              if (constraints.maxWidth >= 700)
                                Row(
                                  children: [
                                    Expanded(child: spotify),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(child: apple),
                                  ],
                                )
                              else ...[
                                spotify,
                                const SizedBox(height: AppSpacing.sm),
                                apple,
                              ],
                              const SizedBox(height: AppSpacing.sm),
                              lastfm,
                            ],
                          );
                        },
                      ),
                      AnimatedSize(
                        duration: AppMotion.emphasized,
                        curve: AppMotion.enter,
                        alignment: Alignment.topCenter,
                        child: _lastfm_expanded
                            ? Padding(
                                padding: const EdgeInsets.only(top: AppSpacing.sm),
                                child: LastfmSetupFlow(
                                  on_done: () => setState(
                                    () => _lastfm_expanded = false,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.surface(context),
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          border: Border.all(color: AppColors.line(context)),
                        ),
                        child: Row(
                          children: [
                            MomentGlyph(
                              moment: UiMoment.constellation,
                              size: 38,
                              color: accent,
                              initialActive: true,
                              loop: true,
                              duration: const Duration(seconds: 12),
                              interactive: false,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('What you connect', style: AppTextStyles.label(context)),
                                  const SizedBox(height: 3),
                                  Text(
                                    'We read saved tracks and play counts. We write only to the "cleaned by ReMusic" and "found using ReMusic" playlists.',
                                    style: AppTextStyles.body_small(context),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.screen_h_padding,
                  AppSpacing.sm,
                  AppDimensions.screen_h_padding,
                  AppSpacing.lg,
                ),
                child: Column(
                  children: [
                    if (state.syncing) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          MomentGlyph(
                            moment: UiMoment.dashRing,
                            size: 20,
                            color: accent,
                            initialActive: true,
                            loop: true,
                            interactive: false,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            'Syncing your library…',
                            style: AppTextStyles.body_small(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (state.sync_note != null) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            state.sync_failed
                                ? Icons.cloud_off_rounded
                                : Icons.info_outline_rounded,
                            size: 16,
                            color: state.sync_failed
                                ? AppColors.warning(context)
                                : AppColors.inkMuted(context),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              state.sync_note!,
                              style: AppTextStyles.body_small(context).copyWith(
                                color: state.sync_failed
                                    ? AppColors.warning(context)
                                    : AppColors.inkMuted(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (state.sync_failed && state.cached_songs == 0)
                      RemusicButton(
                        label: 'Retry library sync',
                        leading_icon: Icons.refresh_rounded,
                        onTap: vm.retry_sync,
                      )
                    else ...[
                      RemusicButton(
                        label: state.syncing && state.cached_songs == 0
                            ? 'Syncing your library…'
                            : state.cached_songs > 0
                                ? 'Continue to Clear (${state.cached_songs})'
                                : canContinue
                                    ? 'Continue to Clear'
                                    : 'Connect a service to continue',
                        loading: state.syncing && state.cached_songs == 0,
                        disabled: !canContinue,
                        onTap: canContinue
                            ? () => context.go(AppRoutes.swipe)
                            : null,
                      ),
                      if (state.sync_failed && state.cached_songs > 0)
                        TextButton(
                          onPressed: vm.retry_sync,
                          child: const Text('Retry library sync'),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (_pending_oauth != null)
            _OAuthOverlay(
              service: _pending_oauth!,
              onCancel: () => setState(() => _pending_oauth = null),
              onAuthorise: () {
                final service = _pending_oauth!;
                setState(() => _pending_oauth = null);
                switch (service) {
                  case OAuthService.spotify:
                    vm.connect_spotify();
                  case OAuthService.apple:
                    vm.connect_apple();
                  case OAuthService.lastfm:
                    setState(() => _lastfm_expanded = true);
                }
              },
            ),
        ],
      ),
    );
  }
}

class _OAuthOverlay extends StatelessWidget {
  final OAuthService service;
  final VoidCallback onAuthorise;
  final VoidCallback onCancel;

  const _OAuthOverlay({
    required this.service,
    required this.onAuthorise,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: GestureDetector(
        onTap: onCancel,
        child: Container(
          color: Colors.black.withValues(alpha: 0.62),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: GestureDetector(
            onTap: () {},
            child: OAuthSheet(
              service: service,
              on_authorise: onAuthorise,
              on_cancel: onCancel,
            ),
          ),
        ),
      ),
    );
  }
}


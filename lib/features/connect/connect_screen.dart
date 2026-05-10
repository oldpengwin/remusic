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
import '../../shared/widgets/oauth_sheet.dart';
import 'connect_view_model.dart';
import 'widgets/service_button.dart';
import 'widgets/lastfm_setup_flow.dart';

class ConnectScreen extends ConsumerStatefulWidget {
  const ConnectScreen({super.key});

  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends ConsumerState<ConnectScreen> {
  OAuthService? _pending_oauth; // which service's sheet is showing
  bool          _lastfm_expanded = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(connect_view_model_provider);
    final vm    = ref.read(connect_view_model_provider.notifier);

    // Show error snackbar when error state changes
    ref.listen(connect_view_model_provider, (prev, next) {
      if (next.error != null && next.error != prev?.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              next.error!,
              style: const TextStyle(fontFamily: 'Monomakh'),
            ),
            backgroundColor: AppColors.delete_red(context),
            behavior:        SnackBarBehavior.floating,
            duration:        const Duration(seconds: 4),
          ),
        );
        vm.clear_error();
      }
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const AnimatedBg(),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screen_h_padding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),

                  // ── Header ───────────────────────────────────────────────
                  const RemusicLogo(
                    size:          LogoSize.small,
                    show_wordmark: true,
                  ),

                  const SizedBox(height: 28),

                  Text(
                    AppStrings.connect_title,
                    style: TextStyle(
                      fontFamily:  'Monomakh',
                      fontSize:    26,
                      fontWeight:  FontWeight.w500,
                      color:       AppColors.text1(context),
                      height:      1.3,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    AppStrings.connect_body,
                    style: TextStyle(
                      fontFamily: 'Monomakh',
                      fontSize:   15,
                      color:      AppColors.text3(context),
                      height:     1.6,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Service buttons ──────────────────────────────────────
                  ServiceButton(
                    icon:      const Icon(Icons.queue_music_rounded,
                                   size: 20, color: Color(0xFF1DB954)),
                    name:      AppStrings.spotify_name,
                    subtitle:  AppStrings.spotify_sub,
                    connected: state.spotify_connected,
                    loading:   state.spotify_loading,
                    on_tap:    state.spotify_connected
                        ? null
                        : () => setState(() =>
                            _pending_oauth = OAuthService.spotify),
                  ),

                  const SizedBox(height: AppDimensions.item_gap),

                  ServiceButton(
                    icon: Icon(Icons.apple_rounded,
                        size:  20,
                        color: AppColors.text1(context)),
                    name:      AppStrings.apple_name,
                    subtitle:  AppStrings.apple_sub,
                    connected: state.apple_connected,
                    loading:   state.apple_loading,
                    on_tap:    state.apple_connected
                        ? null
                        : () => setState(() =>
                            _pending_oauth = OAuthService.apple),
                  ),

                  const SizedBox(height: AppDimensions.item_gap),

                  // Last.fm — tap to expand setup flow
                  ServiceButton(
                    icon: const Icon(Icons.radio_rounded,
                        size: 20, color: Color(0xFFD51007)),
                    name:      AppStrings.lastfm_name,
                    subtitle:  AppStrings.lastfm_sub,
                    connected: state.lastfm_connected,
                    on_tap: state.lastfm_connected
                        ? null
                        : () => setState(() =>
                            _lastfm_expanded = !_lastfm_expanded),
                  ),

                  // Last.fm setup flow (animated expand)
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    curve:    Curves.easeOutCubic,
                    child: _lastfm_expanded && !state.lastfm_connected
                        ? Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: const LastfmSetupFlow(),
                          )
                        : const SizedBox.shrink(),
                  ),

                  const SizedBox(height: 24),

                  // ── Continue button ──────────────────────────────────────
                  RemusicButton(
                    label:    AppStrings.connect_cta,
                    disabled: !state.can_continue,
                    loading:  state.syncing,
                    on_tap:   state.can_continue
                        ? () {
                            context.go(AppRoutes.swipe);
                          }
                        : null,
                  ),

                  // Sync status
                  if (state.syncing) ...[
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        'Syncing your library…',
                        style: TextStyle(
                          fontFamily: 'Monomakh',
                          fontSize:   13,
                          color:      AppColors.text4(context),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: AppDimensions.screen_v_padding),
                ],
              ),
            ),
          ),

          // ── OAuth sheet overlay ──────────────────────────────────────────
          if (_pending_oauth != null)
            GestureDetector(
              onTap: () => setState(() => _pending_oauth = null),
              child: Container(
                color: Colors.black54,
                child: Center(
                  child: GestureDetector(
                    onTap: () {}, // absorb taps inside sheet
                    child: OAuthSheet(
                      service:      _pending_oauth!,
                      on_authorise: () {
                        final service = _pending_oauth!;
                        setState(() => _pending_oauth = null);
                        _handle_authorise(service, vm);
                      },
                      on_cancel: () =>
                          setState(() => _pending_oauth = null),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _handle_authorise(OAuthService service, ConnectViewModel vm) {
    switch (service) {
      case OAuthService.spotify:
        vm.connect_spotify();
        break;
      case OAuthService.apple:
        vm.connect_apple();
        break;
      case OAuthService.lastfm:
        setState(() => _lastfm_expanded = true);
        break;
    }
  }
}
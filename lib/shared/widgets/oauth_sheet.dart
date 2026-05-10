import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import 'remusic_button.dart';

// OAuth authorisation modal sheet.
// Shown when user taps a service button on the connect screen.
// Mimics a browser OAuth prompt — URL bar, service icon, permission scopes.
// Tapping Authorise triggers the real OAuth flow via app_links deep link.

enum OAuthService { spotify, apple, lastfm }

class OAuthSheet extends StatelessWidget {
  final OAuthService service;
  final VoidCallback on_authorise;
  final VoidCallback on_cancel;

  const OAuthSheet({
    super.key,
    required this.service,
    required this.on_authorise,
    required this.on_cancel,
  });

  String get _url {
    switch (service) {
      case OAuthService.spotify: return AppStrings.oauth_url_spotify;
      case OAuthService.apple:   return AppStrings.oauth_url_apple;
      case OAuthService.lastfm:  return AppStrings.oauth_url_lastfm;
    }
  }

  String get _title {
    switch (service) {
      case OAuthService.spotify: return AppStrings.spotify_name;
      case OAuthService.apple:   return AppStrings.apple_name;
      case OAuthService.lastfm:  return AppStrings.lastfm_name;
    }
  }

  List<String> get _scopes {
    switch (service) {
      case OAuthService.spotify: return AppStrings.oauth_scopes_spotify;
      case OAuthService.apple:   return AppStrings.oauth_scopes_apple;
      case OAuthService.lastfm:  return AppStrings.oauth_scopes_lastfm;
    }
  }

  Widget _service_icon(BuildContext context) {
    switch (service) {
      case OAuthService.spotify:
        return const Icon(Icons.queue_music_rounded,
            size: 22, color: Color(0xFF1DB954));
      case OAuthService.apple:
        return Icon(Icons.apple_rounded,
            size: 22, color: AppColors.text1(context));
      case OAuthService.lastfm:
        return const Icon(Icons.radio_rounded,
            size: 22, color: Color(0xFFD51007));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.all(24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color:        AppColors.bg(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── URL bar ──────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color:        AppColors.input_bg(context),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.lock_rounded,
                    size:  14,
                    color: AppColors.keep_green(context)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _url,
                    style: TextStyle(
                      fontFamily: 'Monomakh',
                      fontSize:   12,
                      color:      AppColors.text4(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Service identity ─────────────────────────────────────────────
          Container(
            padding:      const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color:        AppColors.card_bg(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.border(context),
                width: 0.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width:  40,
                      height: 40,
                      decoration: BoxDecoration(
                        color:        AppColors.input_bg(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(child: _service_icon(context)),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _title,
                          style: TextStyle(
                            fontFamily:  'Monomakh',
                            fontSize:    15,
                            fontWeight:  FontWeight.w500,
                            color:       AppColors.text1(context),
                          ),
                        ),
                        Text(
                          AppStrings.oauth_permission,
                          style: TextStyle(
                            fontFamily: 'Monomakh',
                            fontSize:   12,
                            color:      AppColors.text4(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Text(
                  AppStrings.oauth_requesting,
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   13,
                    color:      AppColors.text3(context),
                  ),
                ),

                const SizedBox(height: 8),

                // Scopes list
                ...List.generate(_scopes.length, (i) {
                  final is_last = i == _scopes.length - 1;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size:  14,
                              color: AppColors.keep_green(context),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _scopes[i],
                              style: TextStyle(
                                fontFamily: 'Monomakh',
                                fontSize:   13,
                                color:      AppColors.text2(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!is_last)
                        Divider(
                          height:    1,
                          thickness: 0.5,
                          color:     AppColors.border(context),
                        ),
                    ],
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Actions ──────────────────────────────────────────────────────
          RemusicButton(
            label:        AppStrings.oauth_authorise,
            on_tap:       on_authorise,
            variant:      ButtonVariant.primary,
            leading_icon: Icons.check_rounded,
          ),

          const SizedBox(height: 10),

          RemusicButton(
            label:   AppStrings.oauth_cancel,
            on_tap:  on_cancel,
            variant: ButtonVariant.secondary,
          ),
        ],
      ),
    );
  }
}

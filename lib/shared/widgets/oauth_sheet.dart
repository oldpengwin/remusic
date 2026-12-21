import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/motion/ui_moment.dart';
import '../../core/theme/app_tokens.dart';
import 'moments/moment_glyph.dart';
import 'remusic_button.dart';

enum OAuthService { spotify, apple, lastfm }

/// The permission explanation before opening the system browser. It mirrors the
/// real OAuth prompt: service, URL and the exact scopes requested.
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
      case OAuthService.spotify:
        return AppStrings.oauth_url_spotify;
      case OAuthService.apple:
        return AppStrings.oauth_url_apple;
      case OAuthService.lastfm:
        return AppStrings.oauth_url_lastfm;
    }
  }

  String get _title {
    switch (service) {
      case OAuthService.spotify:
        return AppStrings.spotify_name;
      case OAuthService.apple:
        return AppStrings.apple_name;
      case OAuthService.lastfm:
        return AppStrings.lastfm_name;
    }
  }

  List<String> get _scopes {
    switch (service) {
      case OAuthService.spotify:
        return AppStrings.oauth_scopes_spotify;
      case OAuthService.apple:
        return AppStrings.oauth_scopes_apple;
      case OAuthService.lastfm:
        return AppStrings.oauth_scopes_lastfm;
    }
  }

  Widget _serviceIcon(BuildContext context) {
    switch (service) {
      case OAuthService.spotify:
        return const Icon(Icons.queue_music_rounded, size: 22, color: Color(0xFF1DB954));
      case OAuthService.apple:
        return Icon(Icons.apple_rounded, size: 24, color: AppColors.ink(context));
      case OAuthService.lastfm:
        return const Icon(Icons.radio_rounded, size: 22, color: Color(0xFFD51007));
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: AppColors.surface(context),
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(color: AppColors.lineStrong(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 44,
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt(context),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  alignment: Alignment.center,
                  child: _serviceIcon(context),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_title, style: AppTextStyles.h4(context)),
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.oauth_permission,
                        style: AppTextStyles.body_small(context),
                      ),
                    ],
                  ),
                ),
                MomentGlyph(
                  moment: UiMoment.lock,
                  size: 28,
                  color: accent,
                  initialActive: true,
                  interactive: false,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt(context),
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Row(
                children: [
                  Icon(Icons.lock_rounded, size: 13, color: AppColors.positive(context)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.oauth_url(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(AppStrings.oauth_requesting, style: AppTextStyles.body_small(context)),
            const SizedBox(height: AppSpacing.xs),
            for (final scope in _scopes)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: MomentGlyph(
                        moment: UiMoment.checkbox,
                        size: 18,
                        color: accent,
                        initialActive: true,
                        interactive: false,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(scope, style: AppTextStyles.body_small(context)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            RemusicButton(
              label: AppStrings.oauth_authorise,
              leading_icon: Icons.open_in_new_rounded,
              onTap: on_authorise,
            ),
            const SizedBox(height: AppSpacing.xs),
            RemusicButton(
              label: AppStrings.oauth_cancel,
              variant: ButtonVariant.ghost,
              onTap: on_cancel,
            ),
          ],
        ),
      ),
    );
  }
}

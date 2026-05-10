import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_strings.dart';
import '../../shared/widgets/animated_bg.dart';
import '../../shared/widgets/remusic_button.dart';

// Privacy Policy screen.
// Navigable from Settings → Privacy Policy and IAP sheet → Privacy Policy link.
// All copy is sourced from AppStrings — matches the live policy at
// privacy@remusic.app / GitHub Pages hosted policy.
// No view model needed — purely static content.

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const AnimatedBg(),
          SafeArea(
            child: Column(
              children: [
                // ── Header ─────────────────────────────────────────────────
                _PrivacyHeader(on_back: () => context.pop()),

                // ── Content ────────────────────────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.screen_h_padding,
                      vertical:   4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Last updated
                        Text(
                          AppStrings.privacy_updated,
                          style: TextStyle(
                            fontFamily: 'Monomakh',
                            fontSize:   12,
                            color:      AppColors.text4(context),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Policy sections
                        _PolicySection(
                          icon:  Icons.storage_rounded,
                          title: AppStrings.privacy_data_title,
                          body:  AppStrings.privacy_data_body,
                        ),
                        _PolicySection(
                          icon:  Icons.music_note_rounded,
                          title: AppStrings.privacy_music_title,
                          body:  AppStrings.privacy_music_body,
                        ),
                        _PolicySection(
                          icon:  Icons.show_chart_rounded,
                          title: AppStrings.privacy_ads_title,
                          body:  AppStrings.privacy_ads_body,
                        ),
                        _PolicySection(
                          icon:  Icons.key_rounded,
                          title: AppStrings.privacy_lastfm_title,
                          body:  AppStrings.privacy_lastfm_body,
                        ),
                        _PolicySection(
                          icon:  Icons.delete_rounded,
                          title: AppStrings.privacy_delete_title,
                          body:  AppStrings.privacy_delete_body,
                        ),

                        // Contact section
                        _ContactSection(),

                        const SizedBox(height: AppDimensions.screen_v_padding),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _PrivacyHeader extends StatelessWidget {
  final VoidCallback on_back;
  const _PrivacyHeader({required this.on_back});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
        vertical:   12,
      ),
      child: Row(
        children: [
          RemusicIconButton(
            icon:            Icons.arrow_back_ios_new_rounded,
            on_tap:          on_back,
            semantics_label: 'Go back',
          ),
          const SizedBox(width: 12),
          Text(
            AppStrings.privacy_title,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    20,
              fontWeight:  FontWeight.w500,
              color:       AppColors.text1(context),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Policy section card ───────────────────────────────────────────────────────

class _PolicySection extends StatelessWidget {
  final IconData icon;
  final String   title;
  final String   body;

  const _PolicySection({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        AppColors.card_bg(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.border(context),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row with icon
          Row(
            children: [
              Icon(
                icon,
                size:  18,
                color: AppColors.accent(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily:  'Monomakh',
                    fontSize:    16,
                    fontWeight:  FontWeight.w500,
                    color:       AppColors.text2(context),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Body
          Text(
            body,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   14,
              color:      AppColors.text3(context),
              height:     1.7,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Contact section ───────────────────────────────────────────────────────────

class _ContactSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        AppColors.card_bg(context),
        borderRadius: BorderRadius.circular(18),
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
              Icon(
                Icons.mail_rounded,
                size:  18,
                color: AppColors.accent(context),
              ),
              const SizedBox(width: 8),
              Text(
                AppStrings.privacy_contact_title,
                style: TextStyle(
                  fontFamily:  'Monomakh',
                  fontSize:    16,
                  fontWeight:  FontWeight.w500,
                  color:       AppColors.text2(context),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Tappable email address
          GestureDetector(
            onTap: () async {
              final uri = Uri(
                scheme:  'mailto',
                path:    AppStrings.privacy_email,
                queryParameters: {
                  'subject': 'ReMusic Privacy Enquiry',
                },
              );
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri);
              }
            },
            child: Text(
              AppStrings.privacy_contact_body,
              style: TextStyle(
                fontFamily:      'Monomakh',
                fontSize:        14,
                color:           AppColors.accent(context),
                decoration:      TextDecoration.underline,
                decorationColor: AppColors.accent(context),
                height:          1.7,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
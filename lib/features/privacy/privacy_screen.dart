import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/motion/ui_moment.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/moments/moment_glyph.dart';
import '../../shared/widgets/remusic_button.dart';
import '../../shared/widgets/remusic_page.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  Future<void> _contact(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: AppStrings.privacy_email,
      query: 'subject=ReMusic privacy question',
    );
    if (!await launchUrl(uri)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Email ${AppStrings.privacy_email}')),
      );
    }
  }

  Future<void> _open_policy(BuildContext context) async {
    final opened = await launchUrl(
      Uri.parse(AppStrings.privacy_url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.privacy_url)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = [
      (Icons.storage_outlined, AppStrings.privacy_data_title, AppStrings.privacy_data_body),
      (Icons.music_note_outlined, AppStrings.privacy_music_title, AppStrings.privacy_music_body),
      (Icons.show_chart_rounded, AppStrings.privacy_ads_title, AppStrings.privacy_ads_body),
      (Icons.key_outlined, AppStrings.privacy_lastfm_title, AppStrings.privacy_lastfm_body),
      (Icons.delete_outline_rounded, AppStrings.privacy_delete_title, AppStrings.privacy_delete_body),
    ];
    return ReMusicPageScaffold(
      maxContentWidth: 680,
      child: Column(
        children: [
          ReMusicHeader(
            title: 'Privacy',
            subtitle: AppStrings.privacy_updated,
            onBack: () => context.pop(),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.screen_h_padding,
                AppSpacing.sm,
                AppDimensions.screen_h_padding,
                AppSpacing.xxxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft(context),
                      borderRadius: BorderRadius.circular(AppRadii.xl),
                      border: Border.all(color: AppColors.accentBorder(context)),
                    ),
                    child: Row(
                      children: [
                        MomentGlyph(
                          moment: UiMoment.lock,
                          size: 44,
                          color: AppColors.accent(context),
                          initialActive: true,
                          interactive: false,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            'ReMusic is local-first. Your library, decisions, taste profile and protection state live on this device.',
                            style: AppTextStyles.body(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface(context),
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      border: Border.all(color: AppColors.line(context)),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < sections.length; i++) ...[
                          _PolicySection(
                            icon: sections[i].$1,
                            title: sections[i].$2,
                            body: sections[i].$3,
                          ),
                          if (i < sections.length - 1)
                            Divider(
                              height: 1,
                              color: AppColors.line(context),
                              indent: AppSpacing.md,
                              endIndent: AppSpacing.md,
                            ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Questions about your data?', style: AppTextStyles.h4(context)),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'The policy is also available on the public ReMusic site. Contact by email if anything here is unclear.',
                    style: AppTextStyles.body_small(context),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  RemusicButton(
                    label: 'Open full policy',
                    leading_icon: Icons.open_in_new_rounded,
                    onTap: () => _open_policy(context),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  RemusicButton(
                    label: 'Email ${AppStrings.privacy_email}',
                    leading_icon: Icons.mail_outline_rounded,
                    variant: ButtonVariant.secondary,
                    onTap: () => _contact(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _PolicySection({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt(context),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Icon(icon, size: 17, color: AppColors.accent(context)),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.label(context)),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: AppTextStyles.body_small(context).copyWith(height: 1.55),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/motion/ui_moment.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/moments/moment_glyph.dart';
import '../../../shared/widgets/remusic_page.dart';

class SettingsToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> on_changed;

  const SettingsToggleRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.on_changed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: '$title. $subtitle',
      child: InkWell(
        onTap: () => on_changed(!value),
        child: _SettingsRowBase(
          icon: icon,
          title: title,
          subtitle: subtitle,
          trailing: MomentGlyph(
            moment: UiMoment.switchToggle,
            size: 46,
            color: AppColors.accent(context),
            active: value,
            initialActive: value,
            interactive: false,
            semanticLabel: '$title ${value ? 'on' : 'off'}',
          ),
        ),
      ),
    );
  }
}

class SettingsActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String action_label;
  final VoidCallback on_tap;
  final Color? action_color;

  const SettingsActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.action_label,
    required this.on_tap,
    this.action_color,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle. $action_label',
      child: InkWell(
        onTap: on_tap,
        child: _SettingsRowBase(
          icon: icon,
          title: title,
          subtitle: subtitle,
          trailing: ReMusicPill(
            label: action_label,
            color: action_color ?? AppColors.accent(context),
          ),
        ),
      ),
    );
  }
}

class _SettingsRowBase extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;

  const _SettingsRowBase({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppDimensions.settings_row_min_h),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: AppDimensions.settings_icon_size,
            height: AppDimensions.settings_icon_size,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt(context),
              borderRadius: BorderRadius.circular(AppDimensions.settings_icon_border_r),
            ),
            child: Icon(icon, size: 17, color: AppColors.ink(context)),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settings_title(context),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settings_sub(context),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          trailing,
        ],
      ),
    );
  }
}

class SettingsGroup extends StatelessWidget {
  final List<Widget> rows;

  const SettingsGroup({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.screen_h_padding),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.line(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: List.generate(rows.length * 2 - 1, (i) {
          if (i.isOdd) {
            return Divider(
              height: 1,
              thickness: 1,
              color: AppColors.line(context),
              indent: AppSpacing.md,
              endIndent: AppSpacing.md,
            );
          }
          return rows[i ~/ 2];
        }),
      ),
    );
  }
}

class SettingsSectionLabel extends StatelessWidget {
  final String text;

  const SettingsSectionLabel({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.screen_h_padding,
        AppSpacing.xl,
        AppDimensions.screen_h_padding,
        AppSpacing.xs,
      ),
      child: Text(
        text.toUpperCase(),
        style: AppTextStyles.section_label(context),
      ),
    );
  }
}

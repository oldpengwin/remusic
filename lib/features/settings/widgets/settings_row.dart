import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';

// Reusable settings row.
// Two variants:
//   toggle  — row with a Switch on the right
//   action  — row with a text button (Disconnect / Connect) on the right
//
// Groups of rows are wrapped in _SettingsGroup in settings_screen.dart
// which handles rounded corners and dividers between rows automatically.

class SettingsToggleRow extends StatelessWidget {
  final IconData icon;
  final String   title;
  final String   subtitle;
  final bool     value;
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
    return _SettingsRowBase(
      icon:  icon,
      title: title,
      subtitle: subtitle,
      trailing: Switch(
        value:     value,
        onChanged: on_changed,
      ),
    );
  }
}

class SettingsActionRow extends StatelessWidget {
  final IconData icon;
  final String   title;
  final String   subtitle;
  final String   action_label;
  final VoidCallback on_tap;
  final Color?   action_color;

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
    return _SettingsRowBase(
      icon:     icon,
      title:    title,
      subtitle: subtitle,
      trailing: GestureDetector(
        onTap: on_tap,
        child: Text(
          action_label,
          style: TextStyle(
            fontFamily:  'Monomakh',
            fontSize:    13,
            color:       action_color ?? AppColors.text3(context),
            decoration:  TextDecoration.underline,
            decorationColor: action_color ?? AppColors.text3(context),
          ),
        ),
      ),
    );
  }
}

// ── Base row ──────────────────────────────────────────────────────────────────

class _SettingsRowBase extends StatelessWidget {
  final IconData icon;
  final String   title;
  final String   subtitle;
  final Widget   trailing;

  const _SettingsRowBase({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(
        minHeight: AppDimensions.settings_row_min_h,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
        vertical:   12,
      ),
      decoration: BoxDecoration(
        color: AppColors.card_bg(context),
      ),
      child: Row(
        children: [
          // Icon container
          Container(
            width:  AppDimensions.settings_icon_size,
            height: AppDimensions.settings_icon_size,
            decoration: BoxDecoration(
              color:        AppColors.input_bg(context),
              borderRadius: BorderRadius.circular(
                AppDimensions.settings_icon_border_r,
              ),
            ),
            child: Icon(
              icon,
              size:  16,
              color: AppColors.text2(context),
            ),
          ),

          const SizedBox(width: 12),

          // Title + subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize:       MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily:  'Monomakh',
                    fontSize:    16,
                    fontWeight:  FontWeight.w500,
                    color:       AppColors.text2(context),
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   12,
                    color:      AppColors.text4(context),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // Trailing widget
          trailing,
        ],
      ),
    );
  }
}

// ── Settings group ─────────────────────────────────────────────────────────────
// Wraps rows with rounded corners and dividers.

class SettingsGroup extends StatelessWidget {
  final List<Widget> rows;

  const SettingsGroup({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.border(context),
          width: 0.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: List.generate(rows.length * 2 - 1, (i) {
          if (i.isOdd) {
            return Divider(
              height:    1,
              thickness: 0.5,
              color:     AppColors.border(context),
            );
          }
          return rows[i ~/ 2];
        }),
      ),
    );
  }
}

// ── Section label ─────────────────────────────────────────────────────────────

class SettingsSectionLabel extends StatelessWidget {
  final String text;

  const SettingsSectionLabel({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left:   AppDimensions.screen_h_padding,
        right:  AppDimensions.screen_h_padding,
        top:    20,
        bottom: 8,
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontFamily:   'Monomakh',
          fontSize:     12,
          fontWeight:   FontWeight.w500,
          color:        AppColors.text4(context),
          letterSpacing:0.96,
        ),
      ),
    );
  }
}
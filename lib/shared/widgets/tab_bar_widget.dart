import 'package:flutter/material.dart';
import 'dart:ui';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_strings.dart';

// Custom tab bar — two tabs: Clear and Discover.
// Positioned at the bottom of the screen, above the home indicator.
// Frosted glass background (BackdropFilter blur).
// Active tab: accent colour icon + label.
// Inactive tab: text4 colour.
// Min touch target: 44pt per Apple HIG (each tab is flex:1 of full width).

enum AppTab { clear, discover }

class RemusicTabBar extends StatelessWidget {
  final AppTab       active_tab;
  final ValueChanged<AppTab> on_tab_change;

  const RemusicTabBar({
    super.key,
    required this.active_tab,
    required this.on_tab_change,
  });

  @override
  Widget build(BuildContext context) {
    final bottom_inset = MediaQuery.of(context).padding.bottom;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: AppDimensions.blur_tab,
          sigmaY: AppDimensions.blur_tab,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.tab_bg(context),
            border: Border(
              top: BorderSide(
                color: AppColors.border(context),
                width: 0.5,
              ),
            ),
          ),
          padding: EdgeInsets.only(
            top:    10,
            bottom: bottom_inset > 0 ? bottom_inset : 12,
          ),
          child: Row(
            children: [
              _TabButton(
                label:     AppStrings.tab_clear,
                icon:      Icons.auto_fix_high_rounded,
                active:    active_tab == AppTab.clear,
                on_tap:    () => on_tab_change(AppTab.clear),
                semantics: 'Clear tab — review your music library',
              ),
              _TabButton(
                label:     AppStrings.tab_discover,
                icon:      Icons.explore_rounded,
                active:    active_tab == AppTab.discover,
                on_tap:    () => on_tab_change(AppTab.discover),
                semantics: 'Discover tab — find new music',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String       label;
  final IconData     icon;
  final bool         active;
  final VoidCallback on_tap;
  final String       semantics;

  const _TabButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.on_tap,
    required this.semantics,
  });

  @override
  Widget build(BuildContext context) {
    final color = active
        ? AppColors.tab_active(context)
        : AppColors.text4(context);

    return Expanded(
      child: Semantics(
        label:    semantics,
        selected: active,
        button:   true,
        child: GestureDetector(
          onTap:      on_tap,
          behavior:   HitTestBehavior.opaque,
          child: SizedBox(
            height: AppDimensions.tab_bar_height,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily:  'Monomakh',
                    fontSize:    12,
                    fontWeight:  FontWeight.w500,
                    color:       color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
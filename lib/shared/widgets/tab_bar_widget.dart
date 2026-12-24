import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/theme/app_tokens.dart';

enum AppTab { clear, discover, you }

/// Bottom padding needed by a scrolling tab page so the dock never covers the
/// last row. Add the safe-area inset on top.
const double kTabBarSpace = 94;

/// The dock is a phone-width object. On a tablet it stays centred at this
/// measure rather than stretching its three targets across the whole screen.
const double kTabBarMaxWidth = 560;

/// A quiet floating dock. The active tab is one authored pill rather than a
/// row of equally loud buttons; every target is at least 48dp.
class RemusicTabBar extends StatelessWidget {
  final AppTab active_tab;
  final ValueChanged<AppTab> on_tab_change;

  const RemusicTabBar({
    super.key,
    required this.active_tab,
    required this.on_tab_change,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final isDark = AppColors.isDark(context);
    final surface = AppColors.surface(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        bottom > 0 ? bottom + 4 : AppSpacing.sm,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kTabBarMaxWidth),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.xl),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                key: const ValueKey('tab-dock'),
                height: AppDimensions.tab_bar_height,
                decoration: BoxDecoration(
                  color: surface.withValues(alpha: isDark ? 0.86 : 0.9),
                  borderRadius: BorderRadius.circular(AppRadii.xl),
                  border: Border.all(color: AppColors.line(context)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.1),
                      blurRadius: 30,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(6),
                child: Row(
                  children: [
                    _TabButton(
                      label: 'Clear',
                      icon: Icons.auto_awesome_rounded,
                      active: active_tab == AppTab.clear,
                      onTap: () => on_tab_change(AppTab.clear),
                      semantics: 'Clear — review songs in your library',
                    ),
                    _TabButton(
                      label: 'Discover',
                      icon: Icons.explore_rounded,
                      active: active_tab == AppTab.discover,
                      onTap: () => on_tab_change(AppTab.discover),
                      semantics: 'Discover — find new music',
                    ),
                    _TabButton(
                      label: 'You',
                      icon: Icons.person_rounded,
                      active: active_tab == AppTab.you,
                      onTap: () => on_tab_change(AppTab.you),
                      semantics: 'You — your library, stats and settings',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  final String semantics;

  const _TabButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
    required this.semantics,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    final muted = AppColors.inkMuted(context);
    return Expanded(
      child: Semantics(
        label: semantics,
        selected: active,
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            onTap: onTap,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            child: AnimatedContainer(
              duration: AppMotion.standard,
              curve: AppMotion.enter,
              constraints: const BoxConstraints(minHeight: AppTargets.minTouch),
              decoration: BoxDecoration(
                color: active ? AppColors.accentSoft(context) : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(
                  color: active ? AppColors.accentBorder(context) : Colors.transparent,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: active ? 1.0 : 0.92,
                    duration: AppMotion.standard,
                    curve: AppMotion.enter,
                    child: Icon(
                      icon,
                      size: 21,
                      color: active ? accent : muted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.tab_label(context, active: active),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

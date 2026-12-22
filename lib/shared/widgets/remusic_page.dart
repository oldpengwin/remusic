import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/theme/app_tokens.dart';
import 'remusic_backdrop.dart';
import 'remusic_button.dart';
import 'remusic_responsive.dart';

/// Shared page wrapper: ground, ambient field and optional safe area.
///
/// On a tablet the page keeps the same full-bleed backdrop while its content
/// is centred at a comfortable measure. A page whose content genuinely needs
/// more width (the Motion Lab, the logbook) passes a larger [maxContentWidth].
class ReMusicPageScaffold extends StatelessWidget {
  final Widget child;
  final bool safeArea;
  final bool resizeToAvoidBottomInset;
  final double maxContentWidth;

  const ReMusicPageScaffold({
    super.key,
    required this.child,
    this.safeArea = true,
    this.resizeToAvoidBottomInset = true,
    this.maxContentWidth = 760,
  });

  @override
  Widget build(BuildContext context) {
    final content = AppContentWidth(
      maxWidth: maxContentWidth,
      child: child,
    );
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const ReMusicBackdrop(),
          if (safeArea) SafeArea(child: content) else content,
        ],
      ),
    );
  }
}

/// Top bar used by pushed pages. The title can carry a display face; the
/// subtitle stays in Inter.
class ReMusicHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;
  final bool centered;

  const ReMusicHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.centered = false,
  });

  @override
  Widget build(BuildContext context) {
    final leading = onBack == null
        ? const SizedBox(width: AppTargets.minTouch)
        : RemusicIconButton(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: onBack,
            semantics_label: 'Go back',
          );
    final titleBlock = Column(
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.h3(context),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body_small(context),
          ),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: titleBlock),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Small capsule label used for state and metadata.
class ReMusicPill extends StatelessWidget {
  final String label;
  final Color? color;
  final Color? background;
  final IconData? icon;

  const ReMusicPill({
    super.key,
    required this.label,
    this.color,
    this.background,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.inkMuted(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background ?? fg.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: fg.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: fg,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

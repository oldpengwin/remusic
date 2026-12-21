import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/tab_bar_widget.dart';

class ActionButtons extends StatelessWidget {
  final VoidCallback on_delete;
  final VoidCallback on_keep;

  const ActionButtons({
    super.key,
    required this.on_delete,
    required this.on_keep,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        bottomInset + kTabBarSpace - 8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ActionButton(
            label: 'Clear',
            tooltip: 'Clear this song from your library',
            color: AppColors.negative(context),
            foreground: AppColors.isDark(context)
                ? const Color(0xFF230A10)
                : Colors.white,
            icon: Icons.close_rounded,
            onTap: on_delete,
          ),
          const SizedBox(width: AppSpacing.xxxl),
          _ActionButton(
            label: 'Keep',
            tooltip: 'Keep this song in your library',
            color: AppColors.positive(context),
            foreground: AppColors.isDark(context)
                ? const Color(0xFF06221A)
                : Colors.white,
            icon: Icons.favorite_rounded,
            onTap: on_keep,
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatefulWidget {
  final String label;
  final String tooltip;
  final Color color;
  final Color foreground;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.tooltip,
    required this.color,
    required this.foreground,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final circle = AnimatedScale(
      scale: _pressed ? 0.92 : 1,
      duration: AppMotion.instant,
      curve: AppMotion.enter,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.26),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Center(
          child: Icon(widget.icon, size: 27, color: widget.foreground),
        ),
      ),
    );

    return Semantics(
      button: true,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip,
        child: Column(
          children: [
            Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.onTap,
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                onHighlightChanged: (value) {
                  if (value == _pressed) return;
                  setState(() => _pressed = value);
                },
                child: circle,
              ),
            ),
            const SizedBox(height: 7),
            Text(widget.label, style: AppTextStyles.label_small(context)),
          ],
        ),
      ),
    );
  }
}

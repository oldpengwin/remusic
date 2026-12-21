import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/motion/ui_moment.dart';
import '../../core/theme/app_tokens.dart';
import 'moments/moment_glyph.dart';

enum ButtonVariant { primary, secondary, outline, danger, ghost }

/// Full-width ReMusic button. 54dp, one radius, press feedback that moves only
/// a little and never overshoots. Loading uses the Dot Ring moment.
class RemusicButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final ButtonVariant variant;
  final IconData? leading_icon;
  final bool loading;
  final bool disabled;
  final bool expand;

  const RemusicButton({
    super.key,
    required this.label,
    required this.onTap,
    this.variant = ButtonVariant.primary,
    this.leading_icon,
    this.loading = false,
    this.disabled = false,
    this.expand = true,
  });

  @override
  State<RemusicButton> createState() => _RemusicButtonState();
}

class _RemusicButtonState extends State<RemusicButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null && !widget.disabled && !widget.loading;
    final colors = _colors(context, widget.variant);
    final borderRadius = BorderRadius.circular(AppRadii.md);
    final label = widget.label;

    final content = AnimatedScale(
      scale: _pressed ? 0.97 : 1,
      duration: AppMotion.instant,
      curve: AppMotion.enter,
      child: Container(
        height: AppDimensions.btn_height,
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: borderRadius,
          border: colors.border,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.loading) ...[
              MomentGlyph(
                moment: UiMoment.dotRing,
                size: 22,
                color: colors.foreground,
                initialActive: true,
                loop: true,
                interactive: false,
              ),
              const SizedBox(width: AppSpacing.xs),
            ] else if (widget.leading_icon != null) ...[
              Icon(widget.leading_icon, size: 19, color: colors.foreground),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                widget.loading ? 'One moment' : label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colors.foreground,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.loading ? '${widget.label}, working' : widget.label,
      child: SizedBox(
        width: widget.expand ? double.infinity : null,
        child: Material(
          color: Colors.transparent,
          borderRadius: borderRadius,
          child: InkWell(
            borderRadius: borderRadius,
            onTap: enabled ? widget.onTap : null,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            onHighlightChanged: (value) {
              if (value == _pressed) return;
              setState(() => _pressed = value);
            },
            child: Opacity(
              opacity: enabled ? 1 : 0.42,
              child: content,
            ),
          ),
        ),
      ),
    );
  }

  _ButtonColors _colors(BuildContext context, ButtonVariant variant) {
    switch (variant) {
      case ButtonVariant.primary:
        return _ButtonColors(
          background: AppColors.accent(context),
          foreground: AppColors.accentOn(context),
          border: null,
        );
      case ButtonVariant.secondary:
        return _ButtonColors(
          background: AppColors.surfaceAlt(context),
          foreground: AppColors.ink(context),
          border: Border.all(color: AppColors.line(context)),
        );
      case ButtonVariant.outline:
        return _ButtonColors(
          background: Colors.transparent,
          foreground: AppColors.ink(context),
          border: Border.all(color: AppColors.lineStrong(context), width: 1.2),
        );
      case ButtonVariant.danger:
        return _ButtonColors(
          background: AppColors.negative(context),
          foreground: AppColors.isDark(context) ? const Color(0xFF19070B) : Colors.white,
          border: null,
        );
      case ButtonVariant.ghost:
        return _ButtonColors(
          background: Colors.transparent,
          foreground: AppColors.accent(context),
          border: null,
        );
    }
  }
}

class _ButtonColors {
  final Color background;
  final Color foreground;
  final BoxBorder? border;

  const _ButtonColors({
    required this.background,
    required this.foreground,
    this.border,
  });
}

/// 48dp icon control. No badge logic lives here.
class RemusicIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final VoidCallback? on_tap;
  final double size;
  final String? semantics_label;
  final String? semantic_label;
  final bool filled;

  const RemusicIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.on_tap,
    this.size = AppDimensions.icon_btn,
    this.semantics_label,
    this.semantic_label,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semantic_label ?? semantics_label,
      button: true,
      child: SizedBox(
        width: mathMax(size, AppTargets.minTouch),
        height: mathMax(size, AppTargets.minTouch),
        child: Material(
          color: filled ? AppColors.surface(context) : Colors.transparent,
          shape: CircleBorder(
            side: BorderSide(
              color: filled ? AppColors.line(context) : Colors.transparent,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap ?? on_tap,
            child: Icon(
              icon,
              size: 20,
              color: AppColors.ink(context),
            ),
          ),
        ),
      ),
    );
  }
}

double mathMax(double a, double b) => a > b ? a : b;

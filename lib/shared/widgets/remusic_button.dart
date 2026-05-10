import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';

// Unified button widget used throughout the app.
// Three variants matching the prototype:
//   primary   — olive bg, sage text  (main actions)
//   secondary — camel bg, charcoal text (secondary actions)
//   danger    — red bg, white text (destructive / upgrade CTA)
//   ghost     — transparent bg, underlined text (cancel / maybe later)
//
// Always full width. Height = AppDimensions.btn_height (56px).
// Scale-down on press (0.97) — matches prototype active:transform:scale(0.97).
// Leading icon optional.

enum ButtonVariant { primary, secondary, danger, ghost }

class RemusicButton extends StatelessWidget {
  final String         label;
  final VoidCallback?  on_tap;
  final ButtonVariant  variant;
  final IconData?      leading_icon;
  final bool           loading;
  final bool           disabled;

  const RemusicButton({
    super.key,
    required this.label,
    required this.on_tap,
    this.variant      = ButtonVariant.primary,
    this.leading_icon,
    this.loading      = false,
    this.disabled     = false,
  });

  @override
  Widget build(BuildContext context) {
    final is_dark    = Theme.of(context).brightness == Brightness.dark;
    final is_enabled = on_tap != null && !disabled && !loading;

    Color bg_color;
    Color fg_color;

    switch (variant) {
      case ButtonVariant.primary:
        bg_color = is_dark
            ? AppColorsDark.accent_cyan
            : AppColorsLight.dusty_olive;
        fg_color = is_dark
            ? AppColorsDark.deep_space
            : AppColorsLight.dry_sage;
        break;
      case ButtonVariant.secondary:
        bg_color = is_dark
            ? AppColorsDark.input_bg
            : AppColorsLight.camel;
        fg_color = is_dark
            ? AppColorsDark.text2
            : AppColorsLight.charcoal;
        break;
      case ButtonVariant.danger:
        bg_color = is_dark
            ? AppColorsDark.delete_red
            : AppColorsLight.accent_red;
        fg_color = Colors.white;
        break;
      case ButtonVariant.ghost:
        bg_color = Colors.transparent;
        fg_color = AppColors.text4(context);
        break;
    }

    if (disabled || !is_enabled) {
      bg_color = bg_color.withOpacity(0.4);
    }

    return _ScaleOnPress(
      enabled: is_enabled,
      on_tap:  on_tap,
      child: Container(
        width:  double.infinity,
        height: AppDimensions.btn_height,
        decoration: BoxDecoration(
          color:        variant == ButtonVariant.ghost
              ? Colors.transparent
              : bg_color,
          borderRadius: BorderRadius.circular(AppDimensions.btn_border_r),
        ),
        child: Material(
          color:        Colors.transparent,
          borderRadius: BorderRadius.circular(AppDimensions.btn_border_r),
          child: InkWell(
            onTap:        is_enabled ? on_tap : null,
            borderRadius: BorderRadius.circular(AppDimensions.btn_border_r),
            splashColor:  fg_color.withOpacity(0.1),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading) ...[
                    SizedBox(
                      width:  20,
                      height: 20,
                      child:  CircularProgressIndicator(
                        strokeWidth: 2,
                        color:       fg_color,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ] else if (leading_icon != null) ...[
                    Icon(leading_icon, color: fg_color, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily:  'Monomakh',
                      fontSize:    AppDimensions.btn_font,
                      color:       fg_color,
                      decoration: variant == ButtonVariant.ghost
                          ? TextDecoration.underline
                          : TextDecoration.none,
                      decorationColor: fg_color,
                    ),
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

// ── Icon button (circular) ────────────────────────────────────────────────────
// Used for the header icon buttons (stats, settings) and back buttons.

class RemusicIconButton extends StatelessWidget {
  final IconData      icon;
  final VoidCallback? on_tap;
  final double        size;
  final String?       semantics_label;

  const RemusicIconButton({
    super.key,
    required this.icon,
    required this.on_tap,
    this.size             = AppDimensions.icon_btn,
    this.semantics_label,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:  semantics_label,
      button: true,
      child: _ScaleOnPress(
        enabled: on_tap != null,
        on_tap:  on_tap,
        child: Container(
          width:  size,
          height: size,
          decoration: BoxDecoration(
            color:        AppColors.card_bg(context),
            shape:        BoxShape.circle,
            border: Border.all(
              color: AppColors.border(context),
              width: 0.5,
            ),
          ),
          child: ClipOval(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap:       on_tap,
                splashColor: AppColors.text2(context).withOpacity(0.1),
                child: Icon(
                  icon,
                  size:  17,
                  color: AppColors.text2(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Scale-on-press wrapper ────────────────────────────────────────────────────

class _ScaleOnPress extends StatefulWidget {
  final Widget       child;
  final bool         enabled;
  final VoidCallback?on_tap;

  const _ScaleOnPress({
    required this.child,
    required this.enabled,
    this.on_tap,
  });

  @override
  State<_ScaleOnPress> createState() => _ScaleOnPressState();
}

class _ScaleOnPressState extends State<_ScaleOnPress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync:    this,
    duration: const Duration(milliseconds: 80),
    lowerBound: 0.97,
    upperBound: 1.0,
    value:    1.0,
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    return GestureDetector(
      onTapDown:   (_) => _ctrl.reverse(),
      onTapUp:     (_) => _ctrl.forward(),
      onTapCancel: ()  => _ctrl.forward(),
      onTap:       widget.on_tap,
      child: ScaleTransition(
        scale: _ctrl,
        child: widget.child,
      ),
    );
  }
}
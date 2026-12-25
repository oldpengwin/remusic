import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/motion/ui_moment.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/moments/moment_glyph.dart';

/// A music-service connection card. The checkbox tick animates from the
/// unconnected outline to the settled check when the connection lands.
class ServiceButton extends StatefulWidget {
  final Widget icon;
  final String name;
  final String subtitle;
  final bool connected;
  final bool loading;
  final VoidCallback? on_tap;

  const ServiceButton({
    super.key,
    required this.icon,
    required this.name,
    required this.subtitle,
    required this.connected,
    this.loading = false,
    this.on_tap,
  });

  @override
  State<ServiceButton> createState() => _ServiceButtonState();
}

class _ServiceButtonState extends State<ServiceButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.on_tap != null && !widget.loading;
    final accent = AppColors.accent(context);
    return Semantics(
      button: true,
      enabled: enabled,
      label: '${widget.name}. ${widget.subtitle}',
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: AppMotion.instant,
        curve: AppMotion.enter,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            onTap: enabled ? widget.on_tap : null,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            onHighlightChanged: (value) {
              if (value == _pressed) return;
              setState(() => _pressed = value);
            },
            child: AnimatedContainer(
              duration: AppMotion.standard,
              curve: AppMotion.enter,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: widget.connected
                    ? AppColors.accentSoft(context)
                    : AppColors.surface(context),
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(
                  color: widget.connected
                      ? AppColors.accentBorder(context)
                      : AppColors.line(context),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt(context),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    alignment: Alignment.center,
                    child: widget.icon,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.name, style: AppTextStyles.label(context)),
                        const SizedBox(height: 3),
                        Text(
                          widget.subtitle,
                          style: AppTextStyles.body_small(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  if (widget.loading)
                    MomentGlyph(
                      moment: UiMoment.dotRing,
                      size: 28,
                      color: accent,
                      initialActive: true,
                      loop: true,
                      interactive: false,
                    )
                  else
                    AnimatedSwitcher(
                      duration: AppMotion.fast,
                      switchInCurve: AppMotion.enter,
                      switchOutCurve: AppMotion.exit,
                      child: widget.connected
                          ? Row(
                              key: const ValueKey('connected'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                MomentGlyph(
                                  moment: UiMoment.checkbox,
                                  size: 28,
                                  color: accent,
                                  active: true,
                                  initialActive: true,
                                  interactive: false,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Connected',
                                  style: AppTextStyles.label_small(context)
                                      .copyWith(color: accent),
                                ),
                              ],
                            )
                          : Row(
                              key: const ValueKey('idle'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.connected ? 'Connected' : 'Connect',
                                  style: AppTextStyles.label_small(context)
                                      .copyWith(color: accent),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.inkMuted(context),
                                ),
                              ],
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

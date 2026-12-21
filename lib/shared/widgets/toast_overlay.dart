import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/motion/ui_moment.dart';
import '../../core/theme/app_tokens.dart';
import 'moments/moment_glyph.dart';

/// Floating message above the card stage. Fades in, fades out; the controller
/// keeps the existing "still deciding" / cleanser / fatigue message behaviour.
class ToastOverlay extends StatefulWidget {
  final ToastOverlayController controller;

  const ToastOverlay({super.key, required this.controller});

  @override
  State<ToastOverlay> createState() => _ToastOverlayState();
}

class _ToastOverlayState extends State<ToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _anim,
    curve: Curves.easeOutCubic,
  );

  String _message = '';

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
  }

  @override
  void dispose() {
    _anim.dispose();
    widget.controller._state = null;
    super.dispose();
  }

  void _show(String message) {
    if (!mounted) return;
    setState(() => _message = message);
    _anim.forward();
  }

  void _hide() {
    if (!mounted) return;
    _anim.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + 122;
    return Positioned(
      left: AppDimensions.screen_h_padding,
      right: AppDimensions.screen_h_padding,
      top: top,
      child: IgnorePointer(
        child: Semantics(
          liveRegion: true,
          child: FadeTransition(
            opacity: _opacity,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface(context),
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.lineStrong(context)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  MomentGlyph(
                    moment: UiMoment.notify,
                    size: 22,
                    color: AppColors.accent(context),
                    initialActive: true,
                    interactive: false,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      _message,
                      style: AppTextStyles.body_small(context).copyWith(
                        color: AppColors.ink(context),
                      ),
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

class ToastOverlayController {
  _ToastOverlayState? _state;

  void show(String message) => _state?._show(message);
  void hide() => _state?._hide();

  bool get is_showing => _state?._anim.value != 0;
}

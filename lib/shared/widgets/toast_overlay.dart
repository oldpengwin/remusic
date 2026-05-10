import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';

// Floating toast notification shown above the action buttons on the swipe screen.
//
// Behaviour matches the prototype exactly:
//   - Stays visible until the next swipe action (not auto-dismissed on a timer)
//   - Fades in on show, fades out on dismiss
//   - "Still deciding?" toast appears after 30s of inactivity
//   - "Added to cleaned by ReMusic" toast appears on delete
//   - "90 songs this hour" fatigue warning appears at threshold
//   - Dismissed immediately when the next card swipes
//
// Usage:
//   Wrap your screen in a Stack and place ToastOverlay as the last child.
//   Control visibility via the show/hide methods on ToastOverlayController.

class ToastOverlay extends StatefulWidget {
  final ToastOverlayController controller;

  const ToastOverlay({super.key, required this.controller});

  @override
  State<ToastOverlay> createState() => _ToastOverlayState();
}

class _ToastOverlayState extends State<ToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync:    this,
    duration: const Duration(milliseconds: 400),
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _anim,
    curve:  Curves.easeInOut,
  );

  String _message      = '';
  bool   _is_html_rich = false; // reserved for future rich text toasts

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
    return Positioned(
      left:   AppDimensions.screen_h_padding,
      right:  AppDimensions.screen_h_padding,
      bottom: AppDimensions.toast_bottom_offset,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _opacity,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color:        AppColors.card_dark_bg(context),
              borderRadius: BorderRadius.circular(AppDimensions.toast_border_r),
            ),
            child: Text(
              _message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Monomakh',
                fontSize:   14,
                color:      AppColors.card_dark_t2(context),
                height:     1.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Controller ────────────────────────────────────────────────────────────────

class ToastOverlayController {
  _ToastOverlayState? _state;

  void show(String message) => _state?._show(message);
  void hide()               => _state?._hide();

  bool get is_showing => _state?._anim.value != 0;
}
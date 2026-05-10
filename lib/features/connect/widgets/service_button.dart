import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

// Service connection button used on the connect screen.
// Two states: unconnected and connected.
// Connected state: pastel green background + olive outline + Connected badge.
// Unconnected state: khaki background.
// Scale-down on press (0.98).
// Min height 64px — well above 44pt tap target.

class ServiceButton extends StatefulWidget {
  final Widget        icon;
  final String        name;
  final String        subtitle;
  final bool          connected;
  final bool          loading;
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

class _ServiceButtonState extends State<ServiceButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync:    this,
    duration: const Duration(milliseconds: 80),
    lowerBound: 0.98,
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
    final is_dark = Theme.of(context).brightness == Brightness.dark;

    final bg_color = widget.connected
        ? (is_dark ? AppColorsDark.charcoal_blue : AppColorsLight.pastel_green)
        : (is_dark ? AppColorsDark.input_bg      : AppColorsLight.khaki);

    final border_color = widget.connected
        ? (is_dark ? AppColorsDark.accent_cyan  : AppColorsLight.dusty_olive)
        : Colors.transparent;

    return GestureDetector(
      onTapDown:   (_) => _ctrl.reverse(),
      onTapUp:     (_) => _ctrl.forward(),
      onTapCancel: ()  => _ctrl.forward(),
      onTap:       widget.on_tap,
      child: ScaleTransition(
        scale: _ctrl,
        child: AnimatedContainer(
          duration:   const Duration(milliseconds: 200),
          padding:    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color:        bg_color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: border_color,
              width: widget.connected ? 2.0 : 0.0,
            ),
          ),
          child: Row(
            children: [
              // Service icon container
              Container(
                width:  42,
                height: 42,
                decoration: BoxDecoration(
                  color:        AppColors.card_bg(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(child: widget.icon),
              ),

              const SizedBox(width: 14),

              // Name + subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.name,
                      style: TextStyle(
                        fontFamily:  'Monomakh',
                        fontSize:    16,
                        fontWeight:  FontWeight.w500,
                        color:       AppColors.text1(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      style: TextStyle(
                        fontFamily: 'Monomakh',
                        fontSize:   13,
                        color:      AppColors.text3(context),
                      ),
                    ),
                  ],
                ),
              ),

              // Loading / connected badge
              if (widget.loading)
                SizedBox(
                  width:  20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color:       AppColors.accent(context),
                  ),
                )
              else if (widget.connected)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size:  16,
                      color: is_dark
                          ? AppColorsDark.accent_cyan
                          : AppColorsLight.dusty_olive,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Connected',
                      style: TextStyle(
                        fontFamily:  'Monomakh',
                        fontSize:    13,
                        fontWeight:  FontWeight.w500,
                        color:       AppColors.text2(context),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

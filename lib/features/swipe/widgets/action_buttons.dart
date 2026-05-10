import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';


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
    final bottom_inset = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left:   52,
        right:  52,
        top:    12,
        // Sit above the tab bar + safe area
        bottom: bottom_inset + AppDimensions.tab_bar_height + 12,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Delete button
          Semantics(
            label:  'Delete song',
            button: true,
            child: _ActionBtn(
              icon:     Icons.close_rounded,
              color:    AppColors.delete_red(context),
              fg:       Colors.white,
              on_tap:   on_delete,
            ),
          ),

          const SizedBox(width: 52),

          // Keep button
          Semantics(
            label:  'Keep song',
            button: true,
            child: _ActionBtn(
              icon:     Icons.favorite_rounded,
              color:    AppColors.keep_green(context),
              fg:       const Color(0xFFC2C5AA),
              on_tap:   on_keep,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatefulWidget {
  final IconData     icon;
  final Color        color;
  final Color        fg;
  final VoidCallback on_tap;

  const _ActionBtn({
    required this.icon,
    required this.color,
    required this.fg,
    required this.on_tap,
  });

  @override
  State<_ActionBtn> createState() => _ActionBtnState();
}

class _ActionBtnState extends State<_ActionBtn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync:      this,
    duration:   const Duration(milliseconds: 100),
    lowerBound: 0.88,
    upperBound: 1.0,
    value:      1.0,
  );

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown:   (_) => _ctrl.reverse(),
      onTapUp:     (_) { _ctrl.forward(); widget.on_tap(); },
      onTapCancel: ()  => _ctrl.forward(),
      child: ScaleTransition(
        scale: _ctrl,
        child: Container(
          width:  AppDimensions.action_btn,
          height: AppDimensions.action_btn,
          decoration: BoxDecoration(
            color:  widget.color,
            shape:  BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color:      widget.color.withOpacity(0.35),
                blurRadius: 20,
                offset:     const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(widget.icon, size: 26, color: widget.fg),
        ),
      ),
    );
  }
}
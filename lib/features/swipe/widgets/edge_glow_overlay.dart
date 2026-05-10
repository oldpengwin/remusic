import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';


class EdgeGlowOverlay extends StatelessWidget {
  final double drag_x;

  const EdgeGlowOverlay({super.key, required this.drag_x});

  @override
  Widget build(BuildContext context) {
    final intensity = (drag_x.abs() / 120).clamp(0.0, 1.0);
    final base      = 0.18;
    final max_add   = 0.62;

    final delete_opacity = drag_x < 0 ? base + intensity * max_add : base;
    final keep_opacity   = drag_x > 0 ? base + intensity * max_add : base;

    return Stack(
      children: [
        // Left — delete glow
        Positioned(
          left: 0, top: 0, bottom: 0,
          child: IgnorePointer(
            child: Container(
              width: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end:   Alignment.centerRight,
                  colors: [
                    AppColors.glow_delete(context).withOpacity(delete_opacity),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),

        // Right — keep glow
        Positioned(
          right: 0, top: 0, bottom: 0,
          child: IgnorePointer(
            child: Container(
              width: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end:   Alignment.centerLeft,
                  colors: [
                    AppColors.glow_keep(context).withOpacity(keep_opacity),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
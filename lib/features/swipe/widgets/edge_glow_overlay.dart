import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Directional edge light for a drag. The glow is a hint, not a button: it
/// grows with drag distance and never blocks the card.
class EdgeGlowOverlay extends StatelessWidget {
  final double drag_x;

  const EdgeGlowOverlay({super.key, required this.drag_x});

  @override
  Widget build(BuildContext context) {
    final intensity = (drag_x.abs() / 120).clamp(0.0, 1.0);
    final deleteOpacity = (0.12 + (drag_x < 0 ? intensity * 0.65 : 0)).clamp(0.0, 0.8);
    final keepOpacity = (0.12 + (drag_x > 0 ? intensity * 0.65 : 0)).clamp(0.0, 0.8);

    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 86,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    AppColors.glow_delete(context).withValues(alpha: deleteOpacity),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: 86,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    AppColors.glow_keep(context).withValues(alpha: keepOpacity),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

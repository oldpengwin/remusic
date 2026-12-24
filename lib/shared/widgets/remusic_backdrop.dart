import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// A static ambient ground for ReMusic surfaces.
///
/// This used to run an 18-second full-screen custom-paint loop on every page.
/// The loop forced a repaint of the entire viewport while the rider was
/// scrolling or swiping. The composition remains — a paper/booth ground, a
/// soft accent wash and a bottom vignette — but it is painted once and never
/// asks the raster thread for another frame.
class ReMusicBackdrop extends StatelessWidget {
  const ReMusicBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accent(context);
    final ground = AppColors.bg(context);

    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ground,
          gradient: RadialGradient(
            center: const Alignment(0.75, -0.85),
            radius: 1.05,
            colors: [
              accent.withValues(alpha: isDark ? 0.16 : 0.10),
              ground.withValues(alpha: 0),
            ],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

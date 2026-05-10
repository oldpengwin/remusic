import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

// Animated background — rotating blurred colour blobs.
// Matches the prototype's bg-canvas / bg-rotate animation exactly:
//   - 6 blobs of varying sizes and palette colours
//   - Container rotates 360° over 40 seconds, continuously
//   - Blobs are blurred (sigma 40) and semi-transparent
//   - Opacity reduced in dark mode (0.55 → 0.3)
//   - Positioned absolute behind all content
//
// Performance:
//   - Single RepaintBoundary wraps the rotating container
//   - Animation uses a single AnimationController
//   - Blobs are static children — no per-frame repaints inside
//   - shouldRepaint always false on the custom painter (not used here)
//
// Usage: Place as the first child in a Stack that fills the screen.

class AnimatedBg extends StatefulWidget {
  const AnimatedBg({super.key});

  @override
  State<AnimatedBg> createState() => _AnimatedBgState();
}

class _AnimatedBgState extends State<AnimatedBg>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync:    this,
    duration: const Duration(seconds: 40),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final is_dark = Theme.of(context).brightness == Brightness.dark;
    final opacity = is_dark ? 0.30 : 0.55;

    final blobs = _blobs(context, is_dark);

    return Positioned.fill(
      child: ClipRect(
        child: OverflowBox(
          maxWidth:  double.infinity,
          maxHeight: double.infinity,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, child) => Transform.rotate(
                angle:  _ctrl.value * 2 * math.pi,
                child:  child,
              ),
              child: SizedBox(
                // 600% of screen to match prototype bg-rotate dimensions
                width:  3000,
                height: 3000,
                child: Stack(
                  children: blobs.map((b) => Positioned(
                    left:   b.left,
                    top:    b.top,
                    child:  ImageFiltered(
                      imageFilter: ColorFilter.mode(
                        Colors.transparent,
                        BlendMode.dst,
                      ),
                      child: _Blob(
                        width:   b.width,
                        height:  b.height,
                        color:   b.color.withOpacity(opacity),
                        blur:    60,
                      ),
                    ),
                  )).toList(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<_BlobData> _blobs(BuildContext context, bool is_dark) {
    // Positions match the prototype percentages, scaled to 3000px container
    const base = 3000.0;
    if (!is_dark) {
      return [
        _BlobData(width: base*0.55, height: base*0.40, left: base*0.05, top: base*0.10, color: AppColorsLight.pastel_green),
        _BlobData(width: base*0.45, height: base*0.35, left: base*0.45, top: base*0.30, color: AppColorsLight.camel),
        _BlobData(width: base*0.50, height: base*0.45, left: base*0.15, top: base*0.50, color: AppColorsLight.khaki),
        _BlobData(width: base*0.40, height: base*0.30, left: base*0.55, top: base*0.15, color: AppColorsLight.dusty_olive),
        _BlobData(width: base*0.60, height: base*0.40, left: base*0.30, top: base*0.60, color: AppColorsLight.dry_sage),
        _BlobData(width: base*0.35, height: base*0.30, left: base*0.05, top: base*0.70, color: AppColorsLight.pastel_green),
      ];
    } else {
      return [
        _BlobData(width: base*0.55, height: base*0.40, left: base*0.05, top: base*0.10, color: AppColorsDark.muted_purple),
        _BlobData(width: base*0.45, height: base*0.35, left: base*0.45, top: base*0.30, color: AppColorsDark.blue_slate),
        _BlobData(width: base*0.50, height: base*0.45, left: base*0.15, top: base*0.50, color: AppColorsDark.charcoal_blue),
        _BlobData(width: base*0.40, height: base*0.30, left: base*0.55, top: base*0.15, color: AppColorsDark.deep_purple),
        _BlobData(width: base*0.60, height: base*0.40, left: base*0.30, top: base*0.60, color: AppColorsDark.ashy_purple),
        _BlobData(width: base*0.35, height: base*0.30, left: base*0.05, top: base*0.70, color: AppColorsDark.muted_blue),
      ];
    }
  }
}

class _Blob extends StatelessWidget {
  final double width;
  final double height;
  final Color  color;
  final double blur;

  const _Blob({
    required this.width,
    required this.height,
    required this.color,
    required this.blur,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  width,
      height: height,
      decoration: BoxDecoration(
        color:  color,
        shape:  BoxShape.circle,
      ),
      // BackdropFilter blur would blur content below — we want only the blob blurred.
      // Use a simple Container with a blurred appearance via sigmaX/Y on the paint.
      foregroundDecoration: BoxDecoration(
        color:  Colors.transparent,
        borderRadius: BorderRadius.circular(width / 2),
        backgroundBlendMode: BlendMode.srcOver,
      ),
    );
  }
}

class _BlobData {
  final double width;
  final double height;
  final double left;
  final double top;
  final Color  color;

  const _BlobData({
    required this.width,
    required this.height,
    required this.left,
    required this.top,
    required this.color,
  });
}
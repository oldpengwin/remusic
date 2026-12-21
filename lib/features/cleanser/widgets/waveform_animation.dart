import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';

/// Twenty bars on one canvas, driven by one clock. The old implementation
/// rebuilt twenty AnimatedContainers every frame; this repaints one path.
class WaveformAnimation extends StatefulWidget {
  final bool is_playing;

  const WaveformAnimation({super.key, required this.is_playing});

  @override
  State<WaveformAnimation> createState() => _WaveformAnimationState();
}

class _WaveformAnimationState extends State<WaveformAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    if (widget.is_playing) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(WaveformAnimation old) {
    super.didUpdateWidget(old);
    if (widget.is_playing && !old.is_playing) {
      _ctrl.repeat();
    } else if (!widget.is_playing && old.is_playing) {
      _ctrl.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (reduce) {
        _ctrl.stop();
        _ctrl.value = 0.2;
      } else if (widget.is_playing) {
        _ctrl.repeat();
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    return SizedBox(
      height: AppDimensions.waveform_height,
      width: double.infinity,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => CustomPaint(
            painter: _WavePainter(
              t: _ctrl.value,
              color: accent,
              playing: widget.is_playing,
            ),
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double t;
  final Color color;
  final bool playing;

  const _WavePainter({
    required this.t,
    required this.color,
    required this.playing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final count = AppDimensions.waveform_bar_count;
    final gap = AppDimensions.waveform_bar_gap;
    final barWidth = AppDimensions.waveform_bar_width;
    final totalWidth = count * barWidth + (count - 1) * gap;
    final startX = (size.width - totalWidth) / 2;
    final centerY = size.height / 2;
    final paint = Paint()
      ..color = color
      ..strokeWidth = barWidth
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < count; i++) {
      final phase = i / count * math.pi * 2;
      final wave = playing ? (math.sin(t * math.pi * 2 + phase) + 1) / 2 : 0.18;
      final height = AppDimensions.waveform_bar_min_h +
          wave *
              (AppDimensions.waveform_bar_max_h -
                  AppDimensions.waveform_bar_min_h);
      final x = startX + i * (barWidth + gap) + barWidth / 2;
      canvas.drawLine(
        Offset(x, centerY - height / 2),
        Offset(x, centerY + height / 2),
        paint..color = color.withValues(alpha: 0.35 + 0.65 * wave),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) =>
      old.t != t || old.color != color || old.playing != playing;
}

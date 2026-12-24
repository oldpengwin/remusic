import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';

/// Bars on one canvas, driven by one clock. The painter repaints from the
/// controller directly; neither the widget tree nor the painter is rebuilt for
/// each frame. The same widget serves the ear bath and the compact sleeve
/// preview by taking its dimensions as parameters.
class WaveformAnimation extends StatefulWidget {
  final bool is_playing;
  final double? height;
  final int? bar_count;
  final double? bar_width;
  final double? bar_gap;
  final double? bar_min_h;
  final double? bar_max_h;

  const WaveformAnimation({
    super.key,
    required this.is_playing,
    this.height,
    this.bar_count,
    this.bar_width,
    this.bar_gap,
    this.bar_min_h,
    this.bar_max_h,
  });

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
    if (widget.is_playing && !old.is_playing && !_reduceMotion) {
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
      height: widget.height ?? AppDimensions.waveform_height,
      width: double.infinity,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _WavePainter(
            time: _ctrl,
            color: accent,
            playing: widget.is_playing,
            bar_count: widget.bar_count ?? AppDimensions.waveform_bar_count,
            bar_width: widget.bar_width ?? AppDimensions.waveform_bar_width,
            bar_gap: widget.bar_gap ?? AppDimensions.waveform_bar_gap,
            bar_min_h: widget.bar_min_h ?? AppDimensions.waveform_bar_min_h,
            bar_max_h: widget.bar_max_h ?? AppDimensions.waveform_bar_max_h,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.time,
    required this.color,
    required this.playing,
    required this.bar_count,
    required this.bar_width,
    required this.bar_gap,
    required this.bar_min_h,
    required this.bar_max_h,
  }) : super(repaint: time);

  final Animation<double> time;
  final Color color;
  final bool playing;
  final int bar_count;
  final double bar_width;
  final double bar_gap;
  final double bar_min_h;
  final double bar_max_h;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final totalWidth = bar_count * bar_width + (bar_count - 1) * bar_gap;
    final startX = (size.width - totalWidth) / 2;
    final centerY = size.height / 2;
    final paint = Paint()
      ..strokeWidth = bar_width
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < bar_count; i++) {
      final phase = i / bar_count * math.pi * 2;
      final wave = playing ? (math.sin(t * math.pi * 2 + phase) + 1) / 2 : 0.18;
      final height = bar_min_h + wave * (bar_max_h - bar_min_h);
      final x = startX + i * (bar_width + bar_gap) + bar_width / 2;
      canvas.drawLine(
        Offset(x, centerY - height / 2),
        Offset(x, centerY + height / 2),
        paint..color = color.withValues(alpha: 0.35 + 0.65 * wave),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) =>
      old.color != color ||
      old.playing != playing ||
      old.bar_count != bar_count ||
      old.bar_width != bar_width ||
      old.bar_gap != bar_gap ||
      old.bar_min_h != bar_min_h ||
      old.bar_max_h != bar_max_h;
}

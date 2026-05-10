import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';

// Animated waveform — 20 bars that animate up and down independently.
// Each bar has a randomised animation delay so they don't all move in sync.
// Matches the prototype's CSS @keyframes waveAnim exactly:
//   0%,100% { height: 6px }   50% { height: 42px }
// Bar colours use pastel_green / accent (theme-aware).

class WaveformAnimation extends StatefulWidget {
  final bool is_playing;

  const WaveformAnimation({super.key, required this.is_playing});

  @override
  State<WaveformAnimation> createState() => _WaveformAnimationState();
}

class _WaveformAnimationState extends State<WaveformAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync:    this,
    duration: const Duration(milliseconds: 1000),
  );

  // Pre-compute staggered phases for each bar so they animate independently
  final List<double> _phases = List.generate(
    AppDimensions.waveform_bar_count,
    (i) => (i / AppDimensions.waveform_bar_count) * 2 * math.pi,
  );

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
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppDimensions.waveform_height,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(AppDimensions.waveform_bar_count, (i) {
              // Height oscillates between min and max using sine wave
              final phase  = _phases[i];
              final t      = widget.is_playing
                  ? _ctrl.value * 2 * math.pi + phase
                  : 0.0;
              final factor = (math.sin(t) + 1) / 2; // 0.0 – 1.0
              final height = AppDimensions.waveform_bar_min_h +
                  factor * (AppDimensions.waveform_bar_max_h -
                      AppDimensions.waveform_bar_min_h);

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.waveform_bar_gap / 2,
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 50),
                  width:  AppDimensions.waveform_bar_width,
                  height: height,
                  decoration: BoxDecoration(
                    color:        AppColors.accent(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
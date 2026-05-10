import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

// Large countdown number shown during the cleanser.
// Animates with a scale pulse on each tick — subtle visual feedback
// that the timer is advancing without being distracting.

class CountdownDisplay extends StatefulWidget {
  final int seconds;

  const CountdownDisplay({super.key, required this.seconds});

  @override
  State<CountdownDisplay> createState() => _CountdownDisplayState();
}

class _CountdownDisplayState extends State<CountdownDisplay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync:    this,
    duration: const Duration(milliseconds: 200),
    lowerBound: 0.92,
    upperBound: 1.0,
    value:    1.0,
  );

  @override
  void didUpdateWidget(CountdownDisplay old) {
    super.didUpdateWidget(old);
    if (widget.seconds != old.seconds) {
      // Pulse on each tick
      _ctrl.reverse().then((_) {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _ctrl,
      child: Text(
        '${widget.seconds}',
        style: TextStyle(
          fontFamily:  'Monomakh',
          fontSize:    56,
          fontWeight:  FontWeight.w500,
          color:       AppColors.text1(context),
          height:      1.0,
        ),
      ),
    );
  }
}
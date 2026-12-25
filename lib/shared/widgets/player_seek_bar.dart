import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../domain/services/audio_analysis_service.dart';

/// A deliberately small scrub bar: the sleeve has fixed geometry and the
/// seek gesture must win over the card's swipe gesture. A custom track keeps
/// the touch target compact and lets the thumb move with the real source.
class PlayerSeekBar extends StatefulWidget {
  final ValueListenable<PlaybackProgress> progress;
  final Duration fallbackDuration;
  final ValueChanged<Duration> onSeek;
  final bool enabled;
  final Color activeColor;
  final Color trackColor;
  final Color labelColor;

  const PlayerSeekBar({
    super.key,
    required this.progress,
    required this.fallbackDuration,
    required this.onSeek,
    required this.enabled,
    this.activeColor = Colors.white,
    this.trackColor = const Color(0x55FFFFFF),
    this.labelColor = const Color(0xB8FFFFFF),
  });

  @override
  State<PlayerSeekBar> createState() => _PlayerSeekBarState();
}

class _PlayerSeekBarState extends State<PlayerSeekBar> {
  double? _dragFraction;

  String _format(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PlaybackProgress>(
      valueListenable: widget.progress,
      builder: (context, live, _) {
        final duration = live.duration > Duration.zero
            ? live.duration
            : widget.fallbackDuration;
        final durationMs = duration.inMilliseconds;
        final liveFraction = widget.enabled && durationMs > 0
            ? (live.position.inMilliseconds / durationMs).clamp(0.0, 1.0)
            : 0.0;
        final fraction = (_dragFraction ?? liveFraction).clamp(0.0, 1.0);
        final position = Duration(
          milliseconds: (durationMs * fraction).round(),
        );

        void dragTo(Offset local, double width) {
          if (!widget.enabled || width <= 0) return;
          setState(() => _dragFraction = (local.dx / width).clamp(0.0, 1.0));
        }

        void commit() {
          final drag = _dragFraction;
          if (drag == null) return;
          setState(() => _dragFraction = null);
          if (durationMs <= 0) return;
          widget.onSeek(
            Duration(milliseconds: (durationMs * drag).round()),
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 20,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: widget.enabled
                        ? (details) {
                            dragTo(details.localPosition, width);
                            commit();
                          }
                        : null,
                    onHorizontalDragStart: widget.enabled
                        ? (details) => dragTo(details.localPosition, width)
                        : null,
                    onHorizontalDragUpdate: widget.enabled
                        ? (details) => dragTo(details.localPosition, width)
                        : null,
                    onHorizontalDragEnd:
                        widget.enabled ? (_) => commit() : null,
                    onHorizontalDragCancel:
                        widget.enabled ? () => setState(() => _dragFraction = null) : null,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 2,
                          decoration: BoxDecoration(
                            color: widget.trackColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: fraction,
                          child: Container(
                            height: 2,
                            decoration: BoxDecoration(
                              color: widget.activeColor,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment(fraction * 2 - 1, 0),
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: widget.activeColor,
                              shape: BoxShape.circle,
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x55000000),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 1),
            Row(
              children: [
                Text(
                  _format(position),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontWeight: FontWeight.w600,
                    color: widget.labelColor,
                  ),
                ),
                const Spacer(),
                Text(
                  _format(duration),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontWeight: FontWeight.w600,
                    color: widget.labelColor,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

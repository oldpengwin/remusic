import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../data/models/song_model.dart';
import 'song_card.dart';

// Handles drag physics and the swipe gesture for the song card.
// Reports decisions back via onDelete / onKeep callbacks.
// The card translates and rotates during drag, then flies off-screen on commit.
// Edge glow intensity is reported via onGlowUpdate so EdgeGlowOverlay
// can update independently without rebuilding this widget.

class SwipeCardStack extends StatefulWidget {
  final SongModel?         song;
  final bool               is_playing;
  final VoidCallback       on_play_tap;
  final VoidCallback       on_delete;
  final VoidCallback       on_keep;
  final void Function(double drag_x) on_drag_update;
  final bool               vibration_enabled;

  const SwipeCardStack({
    super.key,
    required this.song,
    required this.is_playing,
    required this.on_play_tap,
    required this.on_delete,
    required this.on_keep,
    required this.on_drag_update,
    this.vibration_enabled = true,
  });

  @override
  SwipeCardStackState createState() => SwipeCardStackState();
}

class SwipeCardStackState extends State<SwipeCardStack>
    with SingleTickerProviderStateMixin {
  double _drag_x    = 0.0;
  bool   _dragging  = false;
  bool   _animating = false;
  bool   _threshold_crossed = false;

  late final AnimationController _fly_ctrl = AnimationController(
    vsync:    this,
    duration: Duration(milliseconds: AppDimensions.swipe_anim_ms),
  );

  late Animation<Offset> _fly_anim;

  @override
  void dispose() {
    _fly_ctrl.dispose();
    super.dispose();
  }

  // ── Gesture handlers ──────────────────────────────────────────────────────

  void _on_pan_start(DragStartDetails _) {
    if (_animating) return;
    _dragging = true;
    _threshold_crossed = false;
  }

  void _on_pan_update(DragUpdateDetails details) {
    if (!_dragging || _animating) return;
    setState(() => _drag_x += details.delta.dx);
    widget.on_drag_update(_drag_x);

    // Fire haptic when crossing threshold — once per gesture
    if (!_threshold_crossed &&
        _drag_x.abs() >= AppDimensions.swipe_threshold) {
      _threshold_crossed = true;
      HapticsUtil.swipe_threshold(enabled: widget.vibration_enabled);
    }
  }

  void _on_pan_end(DragEndDetails details) {
    if (!_dragging || _animating) return;
    _dragging = false;

    if (_drag_x.abs() >= AppDimensions.swipe_threshold) {
      _commit(_drag_x > 0);
    } else {
      _snap_back();
    }
  }

  // ── Commit swipe ──────────────────────────────────────────────────────────

  void _commit(bool is_keep) {
    _animating = true;
    final dir  = is_keep ? 1.0 : -1.0;

    _fly_anim = Tween<Offset>(
      begin: Offset(_drag_x, 0),
      end:   Offset(dir * AppDimensions.swipe_exit_offset, _drag_x * 0.05),
    ).animate(CurvedAnimation(parent: _fly_ctrl, curve: Curves.easeOutCubic));

    _fly_ctrl.forward(from: 0).then((_) {
      if (!mounted) return;
      _fly_ctrl.reset();
      setState(() {
        _drag_x    = 0;
        _animating = false;
      });
      widget.on_drag_update(0);
      if (is_keep) {
        widget.on_keep();
      } else {
        widget.on_delete();
      }
    });
  }

  void _snap_back() {
    _fly_anim = Tween<Offset>(
      begin: Offset(_drag_x, 0),
      end:   Offset.zero,
    ).animate(CurvedAnimation(parent: _fly_ctrl, curve: Curves.elasticOut));

    _fly_ctrl.forward(from: 0).then((_) {
      if (!mounted) return;
      _fly_ctrl.reset();
      setState(() {
        _drag_x    = 0;
        _animating = false;
      });
      widget.on_drag_update(0);
    });
  }

  // ── Button-triggered swipes ───────────────────────────────────────────────

  void trigger_delete() {
    if (_animating) return;
    setState(() => _drag_x = -10);
    _commit(false);
  }

  void trigger_keep() {
    if (_animating) return;
    setState(() => _drag_x = 10);
    _commit(true);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (widget.song == null) return const SizedBox.shrink();

    final rotation = _drag_x * AppDimensions.swipe_rotation_factor * (math.pi / 180);
    final opacity  = (1.0 - (_drag_x.abs() / 300)).clamp(0.55, 1.0);

    // During fly animation, use animated offset; during drag, use raw offset
    Widget card = SongCard(
      song:       widget.song!,
      is_playing: widget.is_playing,
      on_play_tap:widget.on_play_tap,
    );

    if (_animating) {
      card = AnimatedBuilder(
        animation: _fly_ctrl,
        builder: (_, child) {
          final offset  = _fly_anim.value;
          final anim_rot= offset.dx * AppDimensions.swipe_rotation_factor * (math.pi / 180);
          return Transform.translate(
            offset: offset,
            child: Transform.rotate(
              angle: anim_rot,
              child: child,
            ),
          );
        },
        child: card,
      );
    } else {
      card = Transform.translate(
        offset: Offset(_drag_x, 0),
        child: Transform.rotate(
          angle:   rotation,
          child:   Opacity(opacity: opacity, child: card),
        ),
      );
    }

    return GestureDetector(
      onPanStart:  _on_pan_start,
      onPanUpdate: _on_pan_update,
      onPanEnd:    _on_pan_end,
      child: card,
    );
  }
}

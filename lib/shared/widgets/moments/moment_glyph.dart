import 'package:flutter/material.dart';

import '../../../core/motion/ui_moment.dart';
import '../../../core/theme/app_tokens.dart';
import 'moment_painter.dart';

/// A single UI Moments interaction. The 36 glyphs share one stateful shell and
/// one painter; each variant supplies its own motion inside the painter.
class MomentGlyph extends StatefulWidget {
  final UiMoment moment;
  final double size;
  final Color? color;
  final bool? active;
  final bool initialActive;
  final bool loop;
  final bool interactive;
  final VoidCallback? onTap;
  final Duration? duration;
  final String? semanticLabel;

  const MomentGlyph({
    super.key,
    required this.moment,
    this.size = 48,
    this.color,
    this.active,
    this.initialActive = false,
    this.loop = false,
    this.interactive = true,
    this.onTap,
    this.duration,
    this.semanticLabel,
  });

  @override
  State<MomentGlyph> createState() => _MomentGlyphState();
}

class _MomentGlyphState extends State<MomentGlyph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late bool _active;
  bool _reduceMotion = false;

  bool get _controlled => widget.active != null;

  @override
  void initState() {
    super.initState();
    _active = widget.active ?? widget.initialActive;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration ?? _durationFor(widget.moment),
    )..value = _active ? 1 : 0;
    if (_active && widget.loop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyMotion();
      });
    }
  }

  @override
  void didUpdateWidget(covariant MomentGlyph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != null && widget.active != oldWidget.active) {
      _active = widget.active!;
      _applyMotion();
    }
    if (widget.loop != oldWidget.loop || widget.moment != oldWidget.moment) {
      _applyMotion();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      _applyMotion();
    }
  }

  void _applyMotion() {
    if (!mounted) return;
    if (_reduceMotion) {
      _controller.stop();
      _controller.value = _active ? 1 : 0;
      return;
    }
    if (widget.loop) {
      if (_active) {
        if (!_controller.isAnimating) _controller.repeat();
      } else {
        _controller.stop();
        _controller.value = 0;
      }
    } else if (_active) {
      _controller.animateTo(
        1,
        duration: widget.duration ?? _durationFor(widget.moment),
        curve: AppMotion.enter,
      );
    } else {
      _controller.animateBack(
        0,
        duration: AppMotion.fast,
        curve: AppMotion.enter,
      );
    }
  }

  void _handleTap() {
    if (!widget.interactive) return;
    if (_controlled) {
      widget.onTap?.call();
      return;
    }
    setState(() => _active = !_active);
    widget.onTap?.call();
    _applyMotion();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.onSurface;
    final label = widget.semanticLabel ?? widget.moment.spec.label;
    final child = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: Size.square(widget.size),
          painter: MomentPainter(
            moment: widget.moment,
            progress: _controller.value,
            color: color,
            active: _active,
          ),
        ),
      ),
    );

    if (!widget.interactive) {
      return ExcludeSemantics(child: child);
    }

    return Semantics(
      label: label,
      button: true,
      toggled: _active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: child,
      ),
    );
  }
}

Duration _durationFor(UiMoment moment) {
  switch (moment) {
    case UiMoment.orbitPair:
    case UiMoment.wireCube:
    case UiMoment.pendulum:
    case UiMoment.twistLines:
    case UiMoment.dotRing:
    case UiMoment.dotGrid:
    case UiMoment.constellation:
      return const Duration(milliseconds: 2200);
    case UiMoment.like:
    case UiMoment.favorite:
    case UiMoment.notify:
      return const Duration(milliseconds: 620);
    case UiMoment.playPause:
    case UiMoment.send:
    case UiMoment.submit:
    case UiMoment.menu:
    case UiMoment.copy:
    case UiMoment.download:
    case UiMoment.refresh:
    case UiMoment.lock:
    case UiMoment.thumbsUp:
      return const Duration(milliseconds: 520);
    default:
      return const Duration(milliseconds: 420);
  }
}

import 'package:flutter/material.dart';

/// Window-size decisions shared by the phone and tablet layouts.
///
/// The numbers are logical pixels, not device models, so Split View, Stage
/// Manager and resizable windows all take the same path as a device rotation.
class AppBreakpoints {
  AppBreakpoints._();

  /// Below this width every page uses the one-column phone layout.
  static const double twoPane = 800;

  /// The point at which a card grid can add columns rather than grow rows.
  static const double expanded = 1000;
}

/// Centres a full-height page inside a readable measure without changing the
/// background, which stays full bleed behind it.
class AppContentWidth extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const AppContentWidth({
    super.key,
    required this.child,
    required this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final inset = width.isFinite && width > maxWidth
            ? (width - maxWidth) / 2
            : 0.0;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: child,
        );
      },
    );
  }
}

import 'package:flutter/animation.dart';

/// Spacing, shape and motion tokens. One rhythm for the whole app.
class AppSpacing {
  AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
  static const double huge = 56;
}

class AppRadii {
  AppRadii._();

  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

class AppMotion {
  AppMotion._();

  static const Duration instant = Duration(milliseconds: 90);
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration emphasized = Duration(milliseconds: 360);
  static const Duration focal = Duration(milliseconds: 460);
  static const Duration ambient = Duration(milliseconds: 9000);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve glide = Curves.easeOutQuart;
  static const Curve spring = Curves.easeOutBack;

  /// A gesture that crosses this distance is a decision, not a peek.
  static const double swipeThreshold = 104;
}

class AppTargets {
  AppTargets._();

  static const double minTouch = 48;
  static const double motionTile = 56;
}

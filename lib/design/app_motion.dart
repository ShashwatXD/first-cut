import 'dart:math' as math;

import 'package:flutter/widgets.dart';

abstract final class AppMotion {
  static const press = Duration(milliseconds: 120);
  static const quick = Duration(milliseconds: 180);
  static const standard = Duration(milliseconds: 350);
  static const cut = Duration(milliseconds: 500);
  static const entrance = Duration(milliseconds: 600);
  static const shimmer = Duration(milliseconds: 2200);

  static const Curve settle = SettleCurve();
  static const Curve leave = Cubic(0.4, 0, 1, 1);

  static const double pressedScale = 0.97;
  static const double entranceOffset = 16;
  static const double entranceBlur = 6;
  static const double discardOffset = 24;

  /// Zero when the user asked the system for less motion.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// A spring without bounce: fast at first, then a long soft stop.
class SettleCurve extends Curve {
  const SettleCurve();

  /// The spring is within 0.1% of its target at this point.
  static const _settledAt = 9.23;

  @override
  double transformInternal(double t) {
    final elapsed = _settledAt * t;
    return 1 - (1 + elapsed) * math.exp(-elapsed);
  }
}

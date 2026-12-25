import 'dart:math' as math;

import 'package:flutter/widgets.dart';

abstract final class AppMotion {
  static const press = Duration(milliseconds: 120);
  static const quick = Duration(milliseconds: 180);
  static const standard = Duration(milliseconds: 350);
  static const cut = Duration(milliseconds: 500);
  static const entrance = Duration(milliseconds: 600);
  static const bubble = Duration(milliseconds: 650);
  static const loader = Duration(milliseconds: 900);
  static const collage = Duration(milliseconds: 1200);
  static const workingLine = Duration(milliseconds: 1600);

  /// How long the finished steps stay before they fade.
  static const resultHold = Duration(milliseconds: 1400);

  /// How long the greeting stands alone.
  static const greetingHold = Duration(milliseconds: 2200);

  /// How long a picked answer shows before the next question.
  static const answerHold = Duration(milliseconds: 800);

  /// How long a message at the top stays.
  static const message = Duration(milliseconds: 2200);
  static const shimmer = Duration(milliseconds: 2200);

  /// The home screen breathes for half of this time and rests for the other
  /// half, so the phone is not drawing all the time.
  static const breath = Duration(seconds: 6);
  static const double breathLift = 3;

  static const Curve settle = SettleCurve();
  static const Curve leave = Cubic(0.4, 0, 1, 1);

  /// The removed ends leave first, then the kept part grows.
  static const Curve cutDiscard = Interval(0, 0.45, curve: leave);
  static const Curve cutExpand = Interval(0.25, 1, curve: settle);

  /// The part of an entrance that one letter or one clip takes.
  static const double letterShare = 0.5;
  static const double clipShare = 0.55;

  /// The part of a message's time in which it comes in, and in which it goes.
  static const double messageEdgeShare = 0.18;
  static const double modalStartScale = 0.96;
  static const double pressedScale = 0.97;
  static const double entranceOffset = 16;
  static const double entranceBlur = 6;
  static const double previewBlur = 14;
  static const double waitingOpacity = 0.5;
  static const double pickedCardRise = 0.15;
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

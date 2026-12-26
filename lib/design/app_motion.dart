import 'dart:math' as math;

import 'package:flutter/widgets.dart';

abstract final class AppMotion {
  static const press = Duration(milliseconds: 120);
  static const quick = Duration(milliseconds: 180);
  static const standard = Duration(milliseconds: 350);
  static const cut = Duration(milliseconds: 500);
  static const entrance = Duration(milliseconds: 600);
  static const loader = Duration(milliseconds: 900);
  static const collage = Duration(milliseconds: 1200);
  static const movingLight = Duration(milliseconds: 2600);

  static const word = Duration(milliseconds: 45);

  static const greetingHold = Duration(milliseconds: 2200);

  static const answerHold = Duration(milliseconds: 800);

  static const message = Duration(milliseconds: 2200);
  static const shimmer = Duration(milliseconds: 2200);

  /// The home screen breathes for half of this time and rests for the other
  /// half, so the phone is not drawing all the time.
  static const breath = Duration(seconds: 6);
  static const double breathLift = 3;

  static const Curve settle = SettleCurve();

  static const double letterShare = 0.5;
  static const double clipShare = 0.55;

  static const double messageEdgeShare = 0.18;
  static const double modalStartScale = 0.96;
  static const double pressedScale = 0.97;
  static const double entranceOffset = 16;
  static const double entranceBlur = 6;
  static const double previewBlur = 14;
  static const double fadingWords = 4;
  static const double iconBreath = 0.18;
  static const double waitingOpacity = 0.5;
  static const double liftedOpacity = 0.85;
  static const double pickedCardRise = 0.15;

  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

class SettleCurve extends Curve {
  const SettleCurve();

  static const _settledAt = 9.23;

  @override
  double transformInternal(double t) {
    final elapsed = _settledAt * t;
    return 1 - (1 + elapsed) * math.exp(-elapsed);
  }
}

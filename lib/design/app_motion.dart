import 'package:flutter/animation.dart';

abstract final class AppMotion {
  static const quick = Duration(milliseconds: 180);
  static const standard = Duration(milliseconds: 320);
  static const curve = Curves.easeOutCubic;
}

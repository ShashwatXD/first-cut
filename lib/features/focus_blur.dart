import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../design/design.dart';

/// Blurs, fades and moves its child by [amount], from 0 (clear) to 1 (gone).
class FocusBlur extends StatelessWidget {
  const FocusBlur({
    super.key,
    required this.amount,
    required this.child,
    this.rise = 1,
    this.offset = AppMotion.entranceOffset,
  });

  final double amount;

  /// 1 moves the child up as it goes, -1 moves it down.
  final double rise;

  /// How far the child moves.
  final double offset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final blur = AppMotion.entranceBlur * amount;
    return Opacity(
      opacity: 1 - amount,
      child: Transform.translate(
        offset: Offset(0, -offset * amount * rise),
        child: ImageFiltered(
          enabled: blur > 0,
          imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: child,
        ),
      ),
    );
  }
}

/// Brings its child up and into focus once.
class FocusIn extends StatelessWidget {
  const FocusIn({
    super.key,
    this.order,
    this.offset = AppMotion.entranceOffset,
    required this.child,
  });

  /// The place in a group that appears one by one, from 0 (first) to 1 (last).
  /// Null for a child that appears alone.
  final double? order;
  final double offset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final order = this.order;
    final start = (order ?? 0) * (1 - AppMotion.clipShare);
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMotion.of(
        context,
        order == null ? AppMotion.cut : AppMotion.collage,
      ),
      curve: order == null
          ? Curves.easeOut
          : Interval(start, start + AppMotion.clipShare, curve: Curves.easeOut),
      builder: (context, progress, child) => FocusBlur(
        amount: 1 - progress,
        rise: -1,
        offset: offset,
        child: child!,
      ),
      child: child,
    );
  }
}

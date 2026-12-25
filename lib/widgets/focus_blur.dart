import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../design/design.dart';

class FocusBlur extends StatelessWidget {
  const FocusBlur({
    super.key,
    required this.amount,
    required this.child,
    this.rise = 1,
    this.offset = AppMotion.entranceOffset,
  });

  final double amount;

  final double rise;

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

class FocusIn extends StatelessWidget {
  const FocusIn({
    super.key,
    this.order,
    this.offset = AppMotion.entranceOffset,
    required this.child,
  });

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

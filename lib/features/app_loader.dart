import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design/design.dart';

/// The only loader in the app: a light that runs around a faint ring.
class AppLoader extends StatefulWidget {
  const AppLoader({super.key});

  @override
  State<AppLoader> createState() => _AppLoaderState();
}

class _AppLoaderState extends State<AppLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: AppMotion.loader,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _turn.reset();
    } else if (!_turn.isAnimating) {
      _turn.repeat();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: RotationTransition(
        turns: _turn,
        child: const CustomPaint(
          size: Size.square(AppSizes.loader),
          painter: _LoaderPainter(),
        ),
      ),
    );
  }
}

class _LoaderPainter extends CustomPainter {
  const _LoaderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final ring = (Offset.zero & size).deflate(AppSizes.loaderStroke / 2);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.loaderStroke;
    canvas.drawOval(ring, stroke..color = AppColors.loaderRing);

    const length = 2 * math.pi * AppSizes.loaderLightShare;
    canvas.drawArc(
      ring,
      0,
      length,
      false,
      stroke
        ..color = AppColors.textPrimary
        ..shader = const SweepGradient(
          endAngle: length,
          colors: [AppColors.loaderRing, AppColors.textPrimary],
        ).createShader(ring),
    );
    // A round front, because the shader would also colour a round tail.
    canvas.drawCircle(
      ring.center + Offset.fromDirection(length, ring.width / 2),
      AppSizes.loaderStroke / 2,
      Paint()..color = AppColors.textPrimary,
    );
  }

  @override
  bool shouldRepaint(_LoaderPainter oldDelegate) => false;
}

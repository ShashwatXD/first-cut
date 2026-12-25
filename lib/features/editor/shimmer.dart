import 'package:flutter/material.dart';

import '../../design/design.dart';

/// A soft light that moves across an area that is still loading.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key});

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: AppMotion.shimmer,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _sweep.reset();
    } else if (!_sweep.isAnimating) {
      _sweep.repeat();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _sweep,
      builder: (context, _) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: const [
              AppColors.surface,
              AppColors.surfaceRaised,
              AppColors.surface,
            ],
            transform: _Slide(_sweep.value * 2 - 1),
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.widths);

  final double widths;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * widths, 0, 0);
}

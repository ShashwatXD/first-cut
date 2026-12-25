import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../widgets/widgets.dart';

class Shimmer extends StatelessWidget {
  const Shimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return LoopBuilder(
      builder: (_, sweep, _) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: const [
              AppColors.surface,
              AppColors.surfaceRaised,
              AppColors.surface,
            ],
            transform: _Slide(sweep * 2 - 1),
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

import 'package:flutter/widgets.dart';

import '../design/design.dart';

/// A soft blue light that rises from the bottom edge.
class BottomGlow extends StatelessWidget {
  const BottomGlow({super.key, this.isLit = true});

  final bool isLit;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: TweenAnimationBuilder(
        tween: Tween<double>(begin: 0, end: isLit ? 1 : 0),
        duration: AppMotion.of(context, AppMotion.collage),
        curve: Curves.easeOut,
        builder: (context, light, child) =>
            Opacity(opacity: light, child: child),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.bottomCenter,
              radius: AppSizes.glowRadius,
              colors: [AppColors.glow, AppColors.glowEnd],
            ),
          ),
          child: SizedBox.expand(),
        ),
      ),
    );
  }
}

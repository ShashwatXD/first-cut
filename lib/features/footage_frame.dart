import 'package:flutter/material.dart';

import '../design/design.dart';
import 'footage_constants.dart';

/// The surface that holds the footage. The welcome card grows into the editor
/// preview because both screens use it.
class FootageFrame extends StatelessWidget {
  const FootageFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: FootageConstants.heroTag,
      createRectTween: (begin, end) => RectTween(begin: begin, end: end),
      flightShuttleBuilder: (_, _, _, _, _) => const _Surface(),
      child: _Surface(child: child),
    );
  }
}

class _Surface extends StatelessWidget {
  const _Surface({this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.cardRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: AppColors.cardOutline),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.cardTop, AppColors.cardBottom],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: radius),
        child: child,
      ),
    );
  }
}

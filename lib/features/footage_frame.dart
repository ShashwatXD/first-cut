import 'package:flutter/material.dart';

import '../design/design.dart';

/// The surface that holds the footage. The welcome card grows into the editor
/// preview because both screens use it.
class FootageFrame extends StatelessWidget {
  const FootageFrame({super.key, required this.child});

  static const _heroTag = 'footage-frame';

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: _heroTag,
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
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        side: const BorderSide(color: AppColors.outline),
      ),
      child: child,
    );
  }
}

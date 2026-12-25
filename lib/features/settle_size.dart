import 'package:flutter/widgets.dart';

import '../design/design.dart';

/// Settles into the size of its child when that changes.
class SettleSize extends StatelessWidget {
  const SettleSize({
    super.key,
    required this.duration,
    required this.child,
    this.alignment = Alignment.topCenter,
    this.clipBehavior = Clip.hardEdge,
  });

  final Duration duration;
  final Alignment alignment;
  final Clip clipBehavior;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      duration: duration,
      curve: AppMotion.settle,
      alignment: alignment,
      clipBehavior: clipBehavior,
      child: child,
    );
  }
}

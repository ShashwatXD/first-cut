import 'package:flutter/material.dart';

import '../design/design.dart';

/// A scroll view that fades where there is more to see.
class EdgeFade extends StatefulWidget {
  const EdgeFade({super.key, required this.child}) : isFromBottom = false;

  /// Scrolls up and down, and starts at the bottom like a chat.
  const EdgeFade.fromBottom({super.key, required this.child})
    : isFromBottom = true;

  final Widget child;
  final bool isFromBottom;

  @override
  State<EdgeFade> createState() => _EdgeFadeState();
}

class _EdgeFadeState extends State<EdgeFade> {
  bool _hasMoreBefore = false;
  bool _hasMoreAfter = false;

  bool _onMetrics(int depth, ScrollMetrics metrics) {
    // A scroll view inside this one has its own fade.
    if (depth > 0) return false;
    final hasMoreBefore = metrics.extentBefore > 0;
    final hasMoreAfter = metrics.extentAfter > 0;
    if (hasMoreBefore != _hasMoreBefore || hasMoreAfter != _hasMoreAfter) {
      setState(() {
        _hasMoreBefore = hasMoreBefore;
        _hasMoreAfter = hasMoreAfter;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final isFromBottom = widget.isFromBottom;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) =>
          _onMetrics(notification.depth, notification.metrics),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) =>
            _onMetrics(notification.depth, notification.metrics),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) {
            final fade =
                AppSizes.edgeFade /
                (isFromBottom ? bounds.height : bounds.width);
            return LinearGradient(
              begin: isFromBottom
                  ? Alignment.bottomCenter
                  : Alignment.centerLeft,
              end: isFromBottom ? Alignment.topCenter : Alignment.centerRight,
              colors: [
                _hasMoreBefore ? Colors.transparent : Colors.black,
                Colors.black,
                Colors.black,
                _hasMoreAfter ? Colors.transparent : Colors.black,
              ],
              stops: [0, fade, 1 - fade, 1],
            ).createShader(bounds);
          },
          child: SingleChildScrollView(
            scrollDirection: isFromBottom ? Axis.vertical : Axis.horizontal,
            reverse: isFromBottom,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

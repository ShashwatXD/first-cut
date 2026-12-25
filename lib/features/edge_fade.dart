import 'package:flutter/material.dart';

import '../design/design.dart';

/// A sideways list that fades out at an edge while there is more behind it.
class EdgeFade extends StatefulWidget {
  const EdgeFade({super.key, required this.child});

  final Widget child;

  @override
  State<EdgeFade> createState() => _EdgeFadeState();
}

class _EdgeFadeState extends State<EdgeFade> {
  bool _hasMoreBefore = false;
  bool _hasMoreAfter = false;

  bool _onMetrics(ScrollMetrics metrics) {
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
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) => _onMetrics(notification.metrics),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) => _onMetrics(notification.metrics),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) {
            final fade = AppSizes.edgeFade / bounds.width;
            return LinearGradient(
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
            scrollDirection: Axis.horizontal,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

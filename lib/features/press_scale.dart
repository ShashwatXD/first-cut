import 'package:flutter/widgets.dart';

import '../design/design.dart';

/// Shrinks its child a little while a finger is on it.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child});

  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _isPressed = false;

  void _setPressed(bool isPressed) => setState(() => _isPressed = isPressed);

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _isPressed ? AppMotion.pressedScale : 1,
        duration: AppMotion.of(context, AppMotion.press),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

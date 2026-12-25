import 'package:flutter/widgets.dart';

import '../design/design.dart';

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

class Pressable extends StatelessWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.isPicked,
  });

  final VoidCallback? onTap;

  final String? label;

  final bool? isPicked;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        selected: isPicked,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: child,
        ),
      ),
    );
  }
}

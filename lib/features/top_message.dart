import 'package:flutter/material.dart';

import '../design/design.dart';
import 'focus_blur.dart';

OverlayEntry? _shownMessage;

/// Shows a short message at the top, over everything else. It takes the place
/// of a message that is still there.
void showMessage(BuildContext context, String message) {
  final overlay = Overlay.of(context, rootOverlay: true);
  _shownMessage?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _TopMessage(
      message: message,
      onDone: () => entry.remove(),
      onGone: () {
        if (_shownMessage == entry) _shownMessage = null;
      },
    ),
  );
  _shownMessage = entry;
  overlay.insert(entry);
}

class _TopMessage extends StatefulWidget {
  const _TopMessage({
    required this.message,
    required this.onDone,
    required this.onGone,
  });

  final String message;
  final VoidCallback onDone;
  final VoidCallback onGone;

  @override
  State<_TopMessage> createState() => _TopMessageState();
}

class _TopMessageState extends State<_TopMessage>
    with SingleTickerProviderStateMixin {
  /// Also measures the reading time, so it must not get shorter when the user
  /// asked for less motion.
  late final AnimationController _life =
      AnimationController(
          vsync: this,
          duration: AppMotion.message,
          animationBehavior: AnimationBehavior.preserve,
        )
        ..addStatusListener((status) {
          if (status.isCompleted) widget.onDone();
        })
        ..forward();

  @override
  void dispose() {
    _life.dispose();
    widget.onGone();
    super.dispose();
  }

  /// 1 while the message is out of sight, 0 while it can be read.
  double _hiddenShare() {
    if (MediaQuery.disableAnimationsOf(context)) return 0;
    const edge = AppMotion.messageEdgeShare;
    final comeIn = const Interval(0, edge, curve: AppMotion.settle);
    final goOut = const Interval(1 - edge, 1, curve: Curves.easeIn);
    return 1 - comeIn.transform(_life.value) + goOut.transform(_life.value);
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.small),
            child: AnimatedBuilder(
              animation: _life,
              builder: (context, child) => FocusBlur(
                amount: _hiddenShare(),
                offset: AppSizes.sendButton,
                child: child!,
              ),
              child: _pill(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill() {
    return Material(
      color: AppColors.surfaceRaised,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(AppSizes.radius),
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
                vertical: AppSpacing.small,
              ),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: AppTypography.chip,
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _life,
              builder: (context, line) => Transform.scale(
                scaleX: _life.value,
                alignment: Alignment.centerLeft,
                child: line,
              ),
              child: const ColoredBox(
                color: AppColors.textPrimary,
                child: SizedBox(height: AppSizes.messageLineHeight),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

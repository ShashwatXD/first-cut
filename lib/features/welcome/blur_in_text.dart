import 'package:flutter/material.dart';

import '../../design/design.dart';

/// Text whose letters come into focus one after another.
class BlurInText extends StatelessWidget {
  const BlurInText(
    this.text, {
    super.key,
    required this.animation,
    required this.style,
  });

  /// The part of the animation that each letter takes.
  static const _letterShare = 0.5;

  final String text;
  final Animation<double> animation;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        if (animation.isCompleted) {
          return Text(text, style: style, textAlign: TextAlign.center);
        }
        final letters = text.characters.toList();
        return Text.rich(
          TextSpan(
            children: [
              for (final (index, letter) in letters.indexed)
                TextSpan(text: letter, style: _styleAt(index / letters.length)),
            ],
          ),
          style: style,
          textAlign: TextAlign.center,
        );
      },
    );
  }

  TextStyle _styleAt(double order) {
    final start = order * (1 - _letterShare);
    final progress = Interval(
      start,
      start + _letterShare,
      curve: Curves.easeOut,
    ).transform(animation.value);
    final blur = AppMotion.entranceBlur * (1 - progress);
    return TextStyle(
      foreground: Paint()
        ..color = AppColors.textPrimary.withValues(alpha: progress)
        ..maskFilter = blur > 0
            ? MaskFilter.blur(BlurStyle.normal, blur)
            : null,
    );
  }
}

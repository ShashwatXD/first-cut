import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'source_card.dart';

class SourceCards extends StatelessWidget {
  const SourceCards({super.key, required this.picked});

  final HeardFrom? picked;

  @override
  Widget build(BuildContext context) {
    final sources = HeardFrom.inGroup(null);
    return _CardFan(
      cardWidth: AppSizes.sourceCardWidth,
      middle: sources.indexOf(picked ?? HeardFrom.friend).toDouble(),
      cards: [
        for (final source in sources)
          SourceCard(
            source: source,
            isPicked: source == picked,
            isDimmed: picked != null && source != picked,
          ),
      ],
    );
  }
}

class FootageCards extends StatelessWidget {
  const FootageCards({super.key, required this.videoKind});

  final VideoKind? videoKind;

  @override
  Widget build(BuildContext context) {
    const photos = AppCollage.photos;
    final first = videoKind?.index ?? 0;
    return _CardFan(
      key: ValueKey(videoKind),
      cardWidth: AppSizes.footageCardWidth,
      middle: (photos.length - 1) / 2,
      cards: [
        for (var index = 0; index < photos.length; index++)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.cardRadius),
            child: Image.asset(
              photos[(first + index) % photos.length],
              height: AppSizes.sceneHeight,
              fit: BoxFit.cover,
            ),
          ),
      ],
    );
  }
}

class _CardFan extends StatelessWidget {
  const _CardFan({
    super.key,
    required this.cards,
    required this.cardWidth,
    required this.middle,
  });

  final List<Widget> cards;
  final double cardWidth;

  final double middle;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.entrance);
    return LayoutBuilder(
      builder: (context, constraints) {
        final firstLeft = (constraints.maxWidth - cardWidth) / 2;
        return ExcludeSemantics(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (index, card) in cards.indexed)
                AnimatedPositioned(
                  duration: duration,
                  curve: AppMotion.settle,
                  left:
                      firstLeft +
                      (index - middle) * (cardWidth + AppSizes.sceneCardGap),
                  top: AppSizes.sceneCardTop + _dropOf(index),
                  width: cardWidth,
                  child: AnimatedRotation(
                    duration: duration,
                    curve: AppMotion.settle,
                    turns: (index - middle) * AppSizes.sceneCardTurns,
                    child: FocusIn(
                      order: (index - middle).abs() / cards.length,
                      offset: AppSizes.sceneHeight,
                      child: card,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  double _dropOf(int index) =>
      AppSizes.sceneCardDrop * (index - middle) * (index - middle);
}

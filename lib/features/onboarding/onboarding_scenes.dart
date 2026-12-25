import 'dart:async';

import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../focus_blur.dart';
import 'onboarding_icons.dart';

/// One card for each answer. The picked card rises and the others get darker.
class SourceCards extends StatelessWidget {
  const SourceCards({super.key, required this.picked});

  final HeardFrom? picked;

  @override
  Widget build(BuildContext context) {
    return _CardRow(
      cardWidth: AppSizes.sourceCardWidth,
      cards: [
        for (final source in HeardFrom.inGroup(null))
          _SourceCard(
            icon: source.icon,
            isPicked: source == picked,
            isDimmed: picked != null && source != picked,
          ),
      ],
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.icon,
    required this.isPicked,
    required this.isDimmed,
  });

  final IconData icon;
  final bool isPicked;
  final bool isDimmed;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.standard);
    return AnimatedSlide(
      duration: duration,
      curve: AppMotion.settle,
      offset: Offset(0, isPicked ? -AppMotion.pickedCardRise : 0),
      child: AnimatedContainer(
        duration: duration,
        height: AppSizes.sceneHeight,
        alignment: Alignment.topLeft,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.small,
          vertical: AppSpacing.medium,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.outline),
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        ),
        foregroundDecoration: BoxDecoration(
          color: isDimmed ? AppColors.previewShade : AppColors.glowEnd,
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        ),
        child: Icon(
          icon,
          size: AppSizes.smallIcon,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Photos of footage. Every pick deals them again in a new order.
class FootageCards extends StatelessWidget {
  const FootageCards({super.key, required this.videoKind});

  final VideoKind? videoKind;

  @override
  Widget build(BuildContext context) {
    const photos = AppCollage.photos;
    final first = videoKind?.index ?? 0;
    return _CardRow(
      key: ValueKey(videoKind),
      cardWidth: AppSizes.footageCardWidth,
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

/// Tilted cards that rise from the bottom edge one after another.
class _CardRow extends StatelessWidget {
  const _CardRow({super.key, required this.cards, required this.cardWidth});

  final List<Widget> cards;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final step = (constraints.maxWidth - cardWidth) / (cards.length - 1);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (index, card) in cards.indexed)
              Positioned(
                left: step * index,
                top: AppSizes.sceneCardTop,
                width: cardWidth,
                child: FocusIn(
                  order: index / cards.length,
                  offset: AppSizes.sceneHeight,
                  child: RotationTransition(
                    turns: AlwaysStoppedAnimation(
                      index.isEven
                          ? -AppSizes.sceneCardTurns
                          : AppSizes.sceneCardTurns,
                    ),
                    child: card,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Counts the seconds on this question, like a camera that is recording.
class RecordingClock extends StatefulWidget {
  const RecordingClock({super.key});

  @override
  State<RecordingClock> createState() => _RecordingClockState();
}

class _RecordingClockState extends State<RecordingClock> {
  late final Timer _ticker;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    const second = Duration(seconds: 1);
    _ticker = Timer.periodic(second, (_) => setState(() => _elapsed += second));
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time = _elapsed.toString().split('.').first.padLeft(8, '0');
    return ExcludeSemantics(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.large),
          child: Align(
            alignment: Alignment.bottomRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedOpacity(
                  duration: AppMotion.of(context, AppMotion.standard),
                  opacity: _elapsed.inSeconds.isEven
                      ? 1
                      : AppMotion.waitingOpacity,
                  child: const Icon(
                    Icons.circle,
                    size: AppSizes.recordingDot,
                    color: AppColors.limit,
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                Text('REC $time', style: AppTypography.time),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'editor_ui_constants.dart';
import 'effect_filter.dart';

/// Slides up under the timeline, so the video stays in view while choosing.
class EditPanel extends StatelessWidget {
  const EditPanel({
    super.key,
    required this.title,
    required this.detail,
    required this.cards,
    required this.onClose,
  });

  final String title;

  /// Which clip or cut the choice is for.
  final String detail;
  final List<Widget> cards;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 1, end: 0),
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.settle,
      builder: (context, away, child) =>
          FractionalTranslation(translation: Offset(0, away), child: child),
      child: GestureDetector(
        // Screen readers use the button, and need its label on its own.
        excludeFromSemantics: true,
        onVerticalDragEnd: (details) {
          if (details.velocity.pixelsPerSecond.dy > 0) onClose();
        },
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.medium),
          decoration: BoxDecoration(
            gradient: AppColors.cardFill,
            border: Border.all(color: AppColors.cardOutline),
            borderRadius: BorderRadius.circular(AppSizes.panelRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.medium,
            children: [
              _header(),
              EdgeFade(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.small,
                  children: cards,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      spacing: AppSpacing.small,
      children: [
        Text(title, style: AppTypography.label),
        Expanded(
          child: Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.time,
          ),
        ),
        SquareIconButton(
          icon: AppIcons.check,
          label: EditorUiConstants.done,
          onTap: onClose,
        ),
      ],
    );
  }
}

class EffectCard extends StatelessWidget {
  const EffectCard({
    super.key,
    required this.effect,
    required this.frame,
    required this.isPicked,
    required this.onTap,
  });

  final PartEffect effect;

  /// A frame of the clip, so the card shows how the clip will look.
  final Uint8List? frame;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _PictureCard(
      label: EditorUiConstants.effectLabels[effect]!,
      isPicked: isPicked,
      onTap: onTap,
      child: ColorFiltered(
        colorFilter: effectFilter(effect),
        child: _Frame(frame),
      ),
    );
  }
}

class TransitionCard extends StatelessWidget {
  const TransitionCard({
    super.key,
    required this.transition,
    required this.before,
    required this.after,
    required this.isPicked,
    required this.onTap,
  });

  final PartTransition transition;
  final Uint8List? before;
  final Uint8List? after;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = transitionColor(transition);
    return _PictureCard(
      label: EditorUiConstants.transitionLabels[transition]!,
      isPicked: isPicked,
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _Frame(before)),
              Expanded(child: _Frame(after)),
            ],
          ),
          if (transition != PartTransition.none)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0),
                    color,
                    color.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Color transitionColor(PartTransition transition) =>
    transition == PartTransition.flashWhite ? Colors.white : Colors.black;

class _PictureCard extends StatelessWidget {
  const _PictureCard({
    required this.label,
    required this.isPicked,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool isPicked;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      isPicked: isPicked,
      onTap: onTap,
      child: SizedBox(
        width: AppSizes.optionCard,
        child: Column(
          spacing: AppSpacing.tiny,
          children: [
            AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.quick),
              width: AppSizes.optionCard,
              height: AppSizes.optionCard,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.radius),
              ),
              foregroundDecoration: BoxDecoration(
                border: Border.all(
                  color: isPicked ? AppColors.selection : AppColors.outline,
                  width: AppSizes.trimBorder,
                ),
                borderRadius: BorderRadius.circular(AppSizes.radius),
              ),
              child: child,
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.time.copyWith(
                color: isPicked
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame(this.bytes);

  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    final bytes = this.bytes;
    if (bytes == null) return const ColoredBox(color: AppColors.surfaceRaised);
    return Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true);
  }
}

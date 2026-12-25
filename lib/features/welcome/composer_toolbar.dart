import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../app_feedback.dart';
import '../editor/prompt_composer.dart';
import '../press_scale.dart';
import '../square_icon_button.dart';
import 'reference_icon.dart';
import 'video_reference.dart';

/// The bottom row of the composer.
class ComposerToolbar extends StatelessWidget {
  const ComposerToolbar({
    super.key,
    required this.reference,
    required this.hasPrompt,
    required this.isPicking,
    required this.onAddReference,
    required this.onRemoveReference,
    required this.onSend,
  });

  final VideoReference? reference;
  final bool hasPrompt;
  final bool isPicking;
  final VoidCallback onAddReference;
  final VoidCallback onRemoveReference;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final reference = this.reference;
    return Row(
      spacing: AppSpacing.small,
      children: [
        Expanded(
          child: AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.standard),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.centerLeft,
              children: [...previous, ?current],
            ),
            child: reference == null
                ? _AddReference(onTap: onAddReference)
                : _ReferenceChip(
                    reference: reference,
                    onRemove: onRemoveReference,
                  ),
          ),
        ),
        SquareIconButton(
          icon: Icons.auto_awesome,
          label: 'Improve prompt',
          isLit: hasPrompt,
          onTap: () => showComingSoon(context),
        ),
        // It needs a video, so sending opens the gallery.
        SendButton(
          isWorking: isPicking,
          onSend: hasPrompt || reference != null ? onSend : null,
        ),
      ],
    );
  }
}

class _AddReference extends StatelessWidget {
  const _AddReference({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: const SizedBox(
            height: AppSizes.sendButton,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.small,
              children: [
                Icon(
                  Icons.add_circle_outline,
                  size: AppSizes.smallIcon,
                  color: AppColors.textSecondary,
                ),
                Flexible(
                  child: Text('Add reference', style: AppTypography.time),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReferenceChip extends StatelessWidget {
  const _ReferenceChip({required this.reference, required this.onRemove});

  final VideoReference reference;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSizes.sendButton,
      padding: const EdgeInsets.only(left: AppSpacing.small),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppSizes.sendRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ReferenceIcon(source: reference.source),
          const SizedBox(width: AppSpacing.small),
          Flexible(
            child: Text(
              reference.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.chip,
            ),
          ),
          Semantics(
            button: true,
            label: 'Remove reference',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onRemove,
              child: const SizedBox.square(
                dimension: AppSizes.sendButton,
                child: Icon(
                  Icons.close,
                  size: AppSizes.stepIcon,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

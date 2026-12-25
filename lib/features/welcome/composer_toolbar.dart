import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'improve_prompt_button.dart';
import 'reference_icon.dart';

class ComposerToolbar extends ConsumerWidget {
  const ComposerToolbar({
    super.key,
    required this.reference,
    required this.field,
    required this.canSend,
    required this.isPicking,
    required this.onAddReference,
    required this.onRemoveReference,
    required this.onSend,
  });

  final VideoReference? reference;
  final TextEditingController field;
  final bool canSend;
  final bool isPicking;
  final VoidCallback onAddReference;
  final VoidCallback onRemoveReference;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reference = this.reference;
    return Row(
      spacing: AppSpacing.small,
      children: [
        Expanded(
          child: Row(
            spacing: reference == null ? AppSpacing.medium : AppSpacing.tiny,
            children: [
              Flexible(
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
              ResolutionButton(
                resolution: ref.watch(outputResolutionProvider),
                onChanged: ref.read(outputResolutionProvider.notifier).choose,
                // Leaves more room for the name of the reference.
                hasIcon: reference == null,
              ),
            ],
          ),
        ),
        ImprovePromptButton(field: field),
        SquareIconButton.send(
          isWorking: isPicking,
          onTap: canSend ? onSend : null,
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
    return Pressable(
      onTap: onTap,
      child: const SizedBox(
        height: AppSizes.sendButton,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.small,
          children: [
            Icon(
              AppIcons.add,
              size: AppSizes.smallIcon,
              color: AppColors.textSecondary,
            ),
            Flexible(
              child: Text(
                'Add reference',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.time,
              ),
            ),
          ],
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
          Pressable(
            label: 'Remove reference',
            onTap: onRemove,
            child: const SizedBox.square(
              dimension: AppSizes.sendButton,
              child: Icon(
                AppIcons.close,
                size: AppSizes.stepIcon,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

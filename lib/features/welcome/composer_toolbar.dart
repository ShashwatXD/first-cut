import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'improve_prompt_button.dart';
import 'reference_icon.dart';

class ComposerToolbar extends StatelessWidget {
  const ComposerToolbar({
    super.key,
    required this.reference,
    required this.field,
    required this.canSend,
    required this.onAddReference,
    required this.onRemoveReference,
    required this.onSend,
  });

  final VideoReference? reference;
  final TextEditingController field;
  final bool canSend;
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
                : RemovableChip(
                    leading: ReferenceIcon(source: reference.source),
                    label: reference.name,
                    removeLabel: 'Remove reference',
                    onRemove: onRemoveReference,
                  ),
          ),
        ),
        ImprovePromptButton(field: field),
        SquareIconButton.send(onTap: canSend ? onSend : null),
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

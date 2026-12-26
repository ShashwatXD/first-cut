import 'package:flutter/material.dart';

import '../design/design.dart';
import 'pressable.dart';

/// Something that goes along with a prompt, until the user takes it off.
class RemovableChip extends StatelessWidget {
  const RemovableChip({
    super.key,
    required this.leading,
    required this.label,
    required this.removeLabel,
    required this.onRemove,
  });

  final Widget leading;
  final String label;
  final String removeLabel;
  final VoidCallback? onRemove;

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
          leading,
          const SizedBox(width: AppSpacing.small),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.chip,
            ),
          ),
          Pressable(
            label: removeLabel,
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

import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../widgets/widgets.dart';
import 'prompt_errors.dart';

class PromptErrorCard extends StatelessWidget {
  const PromptErrorCard({
    super.key,
    required this.error,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final PromptError error;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return FocusIn(
      child: Semantics(
        liveRegion: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.outline),
            borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium,
              AppSpacing.small,
              AppSpacing.small,
              AppSpacing.small,
            ),
            child: Row(
              spacing: AppSpacing.medium,
              children: [
                const Icon(
                  AppIcons.warning,
                  size: AppSizes.smallIcon,
                  color: AppColors.danger,
                ),
                Expanded(child: Text(error.message, style: AppTypography.chip)),
                ?switch (error.action) {
                  PromptErrorAction.retry => AppButton(
                    label: 'Try again',
                    onTap: onRetry,
                  ),
                  PromptErrorAction.openSettings => AppButton(
                    label: 'Settings',
                    onTap: onOpenSettings,
                  ),
                  null => null,
                },
              ],
            ),
          ),
        ),
      ),
    );
  }
}

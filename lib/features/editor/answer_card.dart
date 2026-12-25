import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';

/// What the AI kept, why, and what the user could ask next.
class AnswerCard extends StatelessWidget {
  const AnswerCard({
    super.key,
    required this.result,
    required this.answer,
    required this.onSuggestion,
  });

  final String result;
  final EditAnswer answer;
  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final suggestions = answer.suggestions;
    return FocusIn(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.medium),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.outline),
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              spacing: AppSpacing.small,
              children: [
                const Icon(
                  AppIcons.scissors,
                  size: AppSizes.stepIcon,
                  color: AppColors.textPrimary,
                ),
                Expanded(child: Text(result, style: AppTypography.chip)),
              ],
            ),
            if (answer.reason.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.tiny),
              Text(
                answer.reason,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.time,
              ),
            ],
            if (suggestions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.medium),
              EdgeFade(
                child: Row(
                  spacing: AppSpacing.small,
                  children: [
                    for (final suggestion in suggestions)
                      TapChip(
                        label: suggestion,
                        onTap: () => onSuggestion(suggestion),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

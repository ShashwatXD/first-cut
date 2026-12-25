import 'package:flutter/material.dart';

import '../design/design.dart';
import 'press_scale.dart';

/// A button that is as wide as its text.
class SmallButton extends StatelessWidget {
  const SmallButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isMain = false,
    this.isDangerous = false,
  });

  final String label;

  /// Null while the button cannot be used.
  final VoidCallback? onTap;
  final bool isMain;
  final bool isDangerous;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, AppSizes.smallButtonHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          textStyle: AppTypography.chip,
          backgroundColor: isMain ? AppColors.action : AppColors.surfaceRaised,
          foregroundColor: isDangerous
              ? AppColors.danger
              : isMain
              ? AppColors.onAction
              : AppColors.textPrimary,
        ),
        onPressed: onTap,
        child: Text(label),
      ),
    );
  }
}

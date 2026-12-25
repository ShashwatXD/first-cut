import 'package:flutter/material.dart';

import '../design/design.dart';
import 'pressable.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isMain = false,
    this.isDangerous = false,
  }) : isWide = false;

  const AppButton.wide({super.key, required this.label, required this.onTap})
    : isWide = true,
      isMain = true,
      isDangerous = false;

  final String label;

  final VoidCallback? onTap;
  final bool isWide;
  final bool isMain;
  final bool isDangerous;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: FilledButton(
        style: isWide ? null : _smallStyle(),
        onPressed: onTap,
        child: Text(label),
      ),
    );
  }

  ButtonStyle _smallStyle() => FilledButton.styleFrom(
    minimumSize: const Size(0, AppSizes.smallButtonHeight),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
    textStyle: AppTypography.chip,
    backgroundColor: isMain ? AppColors.action : AppColors.surfaceRaised,
    foregroundColor: isDangerous
        ? AppColors.danger
        : isMain
        ? AppColors.onAction
        : AppColors.textPrimary,
  );
}

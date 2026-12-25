import 'package:flutter/material.dart';

import '../design/design.dart';
import 'pressable.dart';

class TapChip extends StatelessWidget {
  const TapChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.isPicked = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool isPicked;

  @override
  Widget build(BuildContext context) {
    final color = isPicked ? AppColors.onAction : AppColors.textPrimary;
    return Pressable(
      onTap: onTap,
      isPicked: isPicked,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.quick),
        height: AppSizes.chipHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
        decoration: BoxDecoration(
          color: isPicked ? AppColors.action : AppColors.chip,
          borderRadius: BorderRadius.circular(AppSizes.radius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.small,
          children: [
            if (icon case final icon?)
              Icon(icon, size: AppSizes.stepIcon, color: color),
            Flexible(
              child: Text(
                label,
                style: AppTypography.chip.copyWith(
                  color: color,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

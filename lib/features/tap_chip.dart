import 'package:flutter/material.dart';

import '../design/design.dart';
import 'press_scale.dart';

/// A chip that does something once. It has no picked state and no ripple.
class TapChip extends StatelessWidget {
  const TapChip({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: AppSizes.chipHeight,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            decoration: BoxDecoration(
              color: AppColors.chip,
              borderRadius: BorderRadius.circular(AppSizes.radius),
            ),
            child: Text(
              label,
              style: AppTypography.chip.copyWith(fontWeight: FontWeight.w400),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../design/design.dart';
import 'press_scale.dart';

class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isLit = true,
  });

  final IconData icon;

  /// Read by screen readers.
  final String label;
  final VoidCallback onTap;
  final bool isLit;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: AppSizes.sendButton,
            height: AppSizes.sendButton,
            decoration: BoxDecoration(
              color: AppColors.chip,
              borderRadius: BorderRadius.circular(AppSizes.sendRadius),
            ),
            child: Icon(
              icon,
              size: AppSizes.smallIcon,
              color: isLit ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

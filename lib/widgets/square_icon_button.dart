import 'package:flutter/material.dart';

import '../design/design.dart';
import 'app_loader.dart';
import 'pressable.dart';

class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isLit = true,
    this.isWorking = false,
  }) : isMain = false;

  const SquareIconButton.send({
    super.key,
    required this.onTap,
    required this.isWorking,
  }) : icon = AppIcons.send,
       label = 'Send',
       isMain = true,
       isLit = false;

  final IconData icon;

  final String label;

  final VoidCallback? onTap;
  final bool isLit;
  final bool isMain;
  final bool isWorking;

  @override
  Widget build(BuildContext context) {
    final onTap = isWorking ? null : this.onTap;
    final isWhite = isMain && onTap != null;
    return Pressable(
      label: label,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.quick),
        width: AppSizes.sendButton,
        height: AppSizes.sendButton,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isWhite
              ? AppColors.action
              : isMain
              ? AppColors.surfaceRaised
              : AppColors.chip,
          borderRadius: BorderRadius.circular(AppSizes.sendRadius),
        ),
        child: isWorking
            ? const AppLoader()
            : Icon(
                icon,
                size: AppSizes.smallIcon,
                color: isWhite
                    ? AppColors.onAction
                    : isLit
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
      ),
    );
  }
}

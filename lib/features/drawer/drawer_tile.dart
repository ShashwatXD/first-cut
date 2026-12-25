import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../widgets/widgets.dart';

class DrawerTile extends StatelessWidget {
  const DrawerTile({
    super.key,
    required this.leading,
    required this.label,
    required this.onTap,
    this.trailing,
    this.isPicked,
    this.isLit = false,
    this.isFaint = false,
    this.hasBackground = false,
  });

  DrawerTile.icon({
    super.key,
    required IconData icon,
    required this.label,
    required this.onTap,
    this.isPicked,
    this.isLit = false,
    this.isFaint = false,
    this.hasBackground = false,
  }) : leading = Icon(
         icon,
         size: AppSizes.drawerIcon,
         color: _colorOf(isLit: isLit),
       ),
       trailing = null;

  final Widget leading;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  final bool? isPicked;
  final bool isLit;
  final bool isFaint;
  final bool hasBackground;

  static Color _colorOf({required bool isLit}) =>
      isLit ? AppColors.textPrimary : AppColors.textSecondary;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      isPicked: isPicked,
      child: Opacity(
        opacity: isFaint ? AppMotion.waitingOpacity : 1,
        child: Container(
          height: AppSizes.drawerRowHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          decoration: BoxDecoration(
            color: hasBackground ? AppColors.field : null,
            borderRadius: BorderRadius.circular(AppSizes.radius),
          ),
          child: Row(
            spacing: AppSpacing.medium,
            children: [
              SizedBox(
                width: AppSizes.drawerAvatar,
                child: Center(child: leading),
              ),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    color: _colorOf(isLit: isLit),
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

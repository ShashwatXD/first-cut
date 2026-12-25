import 'package:flutter/material.dart';

import '../design/design.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.size = AppSizes.avatar,
    this.isSquare = false,
  });

  final String name;
  final double size;

  final bool isSquare;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          size * (isSquare ? AppSizes.squareAvatarRoundness : 0.5),
        ),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.selection, AppColors.avatarEnd],
        ),
      ),
      child: ExcludeSemantics(
        child: Text(
          name.characters.first.toUpperCase(),
          style: AppTypography.title.copyWith(
            fontSize: size * AppSizes.avatarLetterShare,
            color: AppColors.onSelection,
          ),
        ),
      ),
    );
  }
}

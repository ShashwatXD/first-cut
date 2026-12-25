import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';

extension ReferenceSourceLook on ReferenceSource {
  IconData get icon => switch (this) {
    ReferenceSource.youTube => AppIcons.youTube,
    ReferenceSource.tikTok => AppIcons.tikTok,
    ReferenceSource.instagram => AppIcons.instagram,
    ReferenceSource.phone => AppIcons.film,
  };

  List<Color> get colors => switch (this) {
    ReferenceSource.youTube => AppColors.youTube,
    ReferenceSource.tikTok => AppColors.tikTok,
    ReferenceSource.instagram => AppColors.instagram,
    ReferenceSource.phone => AppColors.phoneVideo,
  };
}

class ReferenceIcon extends StatelessWidget {
  const ReferenceIcon({super.key, required this.source});

  final ReferenceSource source;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.referenceIcon,
      height: AppSizes.referenceIcon,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: source.colors,
        ),
      ),
      child: Icon(
        source.icon,
        size: AppSizes.referenceIcon * 0.6,
        color: AppColors.textPrimary,
      ),
    );
  }
}

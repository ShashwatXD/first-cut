import 'package:flutter/material.dart';

import '../../design/design.dart';
import 'video_reference.dart';

/// The round sign of the place a reference comes from.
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

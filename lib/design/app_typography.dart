import 'package:flutter/painting.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static const title = TextStyle(
    fontSize: 34,
    height: 1.15,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
  static const body = TextStyle(
    fontSize: 16,
    height: 1.4,
    color: AppColors.textSecondary,
  );
  static const button = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);
  static const time = TextStyle(
    fontSize: 14,
    color: AppColors.textSecondary,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

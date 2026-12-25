import 'package:flutter/painting.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static const _displayFamily = 'Newsreader';
  static const interfaceFamily = 'Geist';

  static const display = TextStyle(
    fontFamily: _displayFamily,
    fontSize: 44,
    height: 1.05,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.6,
    color: AppColors.textPrimary,
  );
  static const title = TextStyle(
    fontFamily: _displayFamily,
    fontSize: 32,
    height: 1.1,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );
  static const intro = TextStyle(
    fontFamily: _displayFamily,
    fontSize: 18,
    height: 1.4,
    fontWeight: FontWeight.w300,
    color: AppColors.textSecondary,
  );
  static const body = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 16,
    height: 1.4,
    color: AppColors.textSecondary,
  );
  static const label = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 16,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
  static const button = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
  );
  static const chip = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static const caption = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
  static const time = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 14,
    color: AppColors.textSecondary,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

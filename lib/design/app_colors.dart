import 'package:flutter/painting.dart';

abstract final class AppColors {
  static const background = Color(0xFF08090A);
  static const editorBackground = Color(0xFF141414);
  static const surface = Color(0xFF202020);
  static const cardTop = Color(0xFF262626);
  static const cardBottom = Color(0xFF1D1D1D);
  static const cardFill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [cardTop, cardBottom],
  );
  static const cardOutline = Color(0xFF383838);
  static const chip = Color(0xFF242527);
  static const chipPicked = Color(0xFF3A3B3E);
  static const surfaceRaised = Color(0xFF303030);
  static const outline = Color(0x14FFFFFF);
  static const dashedOutline = Color(0x4DFFFFFF);
  static const homeGlow = Color(0xFF20232F);
  static const homeGlowBright = Color(0xFF283048);
  static const action = Color(0xFFFFFFFF);
  static const onAction = Color(0xFF000000);
  static const selection = Color(0xFFF5F5F5);
  static const selectionTint = Color(0x1FFFFFFF);
  static const movingLight = Color(0x2EFFFFFF);
  static const avatarEnd = Color(0xFF8C8C8C);
  static const onSelection = Color(0xFF141414);
  static const limit = Color(0xFFEB4747);

  static const danger = Color(0xFFF47C7C);
  static const loaderRing = Color(0x1FFFFFFF);
  static const textPrimary = Color(0xFFF5F5F5);
  static const textHint = Color(0xFFB8B8B8);
  static const textSecondary = Color(0xFF999999);
  static const field = Color(0xFF1A1A1A);
  static const modalFrame = Color(0xFF171717);
  static const modalBarrier = Color(0xB3000000);

  static const youTube = [Color(0xFFE8303B), Color(0xFFE8303B)];
  static const tikTok = [Color(0xFF000000), Color(0xFF000000)];
  static const instagram = [Color(0xFF6A3BE4), Color(0xFFF2934B)];
  static const phoneVideo = [chipPicked, chipPicked];
  static const glow = Color(0xFF141D3C);
  static const glowEnd = Color(0x00141D3C);
  static const makingShade = Color(0x4D08090A);
  static const previewShade = Color(0xB308090A);
  static const timelineShade = Color(0xB3141414);
}

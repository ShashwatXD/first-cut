import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../app_loader.dart';
import '../dashed_box.dart';
import '../press_scale.dart';

/// The dashed tile on the top edge of the composer.
class PickVideoTile extends StatelessWidget {
  const PickVideoTile({
    super.key,
    required this.isPicking,
    required this.breath,
    required this.onPick,
  });

  final bool isPicking;

  /// The arrow lifts once each time this changes.
  final int breath;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Tooltip(
        message: 'Pick a video',
        child: Semantics(
          button: true,
          enabled: !isPicking,
          child: GestureDetector(
            onTap: isPicking ? null : onPick,
            child: DashedBox(
              child: Container(
                width: AppSizes.pickTileWidth,
                height: AppSizes.pickTileHeight,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.cardTop,
                  borderRadius: BorderRadius.circular(AppSizes.radius),
                ),
                child: isPicking ? const AppLoader() : _uploadIcon(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _uploadIcon() => _LiftOnce(
    key: ValueKey(breath),
    child: const Icon(
      Icons.file_upload_outlined,
      size: AppSizes.pickTileIcon,
      color: AppColors.textPrimary,
    ),
  );
}

class _LiftOnce extends StatelessWidget {
  const _LiftOnce({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMotion.of(context, AppMotion.collage),
      curve: Curves.easeInOut,
      builder: (context, progress, child) => Transform.translate(
        offset: Offset(0, -AppMotion.breathLift * math.sin(math.pi * progress)),
        child: child,
      ),
      child: child,
    );
  }
}

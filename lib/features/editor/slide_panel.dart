import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../widgets/widgets.dart';

/// Slides up under the timeline, so the video stays in view.
class SlidePanel extends StatelessWidget {
  const SlidePanel({
    super.key,
    required this.title,
    required this.detail,
    required this.closeIcon,
    required this.closeLabel,
    required this.onClose,
    required this.child,
  });

  final String title;
  final String detail;
  final IconData closeIcon;
  final String closeLabel;

  /// Without it the panel cannot be closed now.
  final VoidCallback? onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 1, end: 0),
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.settle,
      builder: (context, away, child) =>
          FractionalTranslation(translation: Offset(0, away), child: child),
      child: GestureDetector(
        // Screen readers use the button, and need its label on its own.
        excludeFromSemantics: true,
        onVerticalDragEnd: (details) {
          if (details.velocity.pixelsPerSecond.dy > 0) onClose?.call();
        },
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.medium),
          decoration: BoxDecoration(
            gradient: AppColors.cardFill,
            border: Border.all(color: AppColors.cardOutline),
            borderRadius: BorderRadius.circular(AppSizes.panelRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.medium,
            children: [_header(), child],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      spacing: AppSpacing.small,
      children: [
        Text(title, style: AppTypography.label),
        Expanded(
          child: Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.time,
          ),
        ),
        if (onClose != null)
          SquareIconButton(icon: closeIcon, label: closeLabel, onTap: onClose),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import 'onboarding_icons.dart';

class SourceCard extends StatelessWidget {
  const SourceCard({
    super.key,
    required this.source,
    required this.isPicked,
    required this.isDimmed,
  });

  final HeardFrom source;
  final bool isPicked;
  final bool isDimmed;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.standard);
    return AnimatedSlide(
      duration: duration,
      curve: AppMotion.settle,
      offset: Offset(0, isPicked ? -AppMotion.pickedCardRise : 0),
      child: AnimatedOpacity(
        duration: duration,
        opacity: isDimmed ? AppMotion.waitingOpacity : 1,
        child: Container(
          height: AppSizes.sceneHeight,
          padding: const EdgeInsets.all(AppSpacing.medium),
          decoration: BoxDecoration(
            gradient: AppColors.cardFill,
            border: Border.all(color: AppColors.cardOutline),
            borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.small,
            children: [_header(), ..._picture()],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      spacing: AppSpacing.small,
      children: [
        Icon(
          source.icon,
          size: AppSizes.smallIcon,
          color: AppColors.textPrimary,
        ),
        Expanded(
          child: Text(
            source.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption,
          ),
        ),
      ],
    );
  }

  List<Widget> _picture() => switch (source) {
    HeardFrom.friend || HeardFrom.community || HeardFrom.aiTools => const [
      _Bar(widthShare: 0.7, height: AppSizes.sceneBubble),
      _Bar(
        widthShare: 0.55,
        height: AppSizes.sceneBubble,
        alignment: Alignment.centerRight,
        color: AppColors.textSecondary,
      ),
    ],
    HeardFrom.google => const [
      _Bar(widthShare: 1, height: AppSizes.sceneBubble),
      _Bar(widthShare: 0.8, color: AppColors.textSecondary),
      _Bar(widthShare: 0.6),
    ],
    _ => const [
      _Bar(widthShare: 0.9),
      _Bar(widthShare: 0.6),
      _Bar(widthShare: 1, height: AppSizes.scenePhoto),
    ],
  };
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.widthShare,
    this.height = AppSpacing.small,
    this.alignment = Alignment.centerLeft,
    this.color = AppColors.chipPicked,
  });

  final double widthShare;
  final double height;
  final Alignment alignment;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: alignment,
      widthFactor: widthShare,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppSpacing.small),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'editor_ui_constants.dart';

/// What the AI does now.
String workText(PromptStatus status) => switch (status) {
  PromptStatus(phase: PromptPhase.uploading, uploadProgress: 0) =>
    'Opening your video',
  PromptStatus(phase: PromptPhase.uploading, uploadProgress: >= 1) =>
    'Getting your video ready',
  PromptStatus(phase: PromptPhase.uploading, :final uploadProgress) =>
    'Sending your video ${(uploadProgress * 100).floor()}%',
  PromptStatus(phase: PromptPhase.fixing) =>
    'That cut did not fit, trying again',
  _ => 'Finding what you described',
};

/// What the AI does with the request, one step after the other.
class PromptSteps extends StatelessWidget {
  const PromptSteps({super.key, required this.status});

  final PromptStatus status;

  @override
  Widget build(BuildContext context) {
    final isUploading = status.phase == PromptPhase.uploading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FocusIn(
          child: Row(
            spacing: AppSpacing.medium,
            children: [
              StepTile(AppIcons.sparkle, isAlive: true),
              Expanded(
                child: Text(EditorUiConstants.plan, style: AppTypography.chip),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        _Step(
          icon: AppIcons.film,
          title: 'Footage',
          detail: isUploading ? workText(status) : 'Gemini has your video',
          isDone: !isUploading,
        ),
        if (!isUploading)
          _Step(
            icon: AppIcons.search,
            title: 'Request',
            detail: workText(status),
            isDone: false,
            isFirst: false,
          ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.icon,
    required this.title,
    required this.detail,
    required this.isDone,
    this.isFirst = true,
  });

  final IconData icon;
  final String title;
  final String detail;
  final bool isDone;

  /// The other steps have a line to the step above.
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final detailText = Text(detail, style: AppTypography.chip);
    return Padding(
      padding: const EdgeInsets.only(left: AppSizes.stepTile),
      child: FocusIn(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isFirst)
              Container(
                width: AppSizes.stepLineWidth,
                height: AppSpacing.medium,
                margin: const EdgeInsets.only(
                  left: (AppSizes.stepTile - AppSizes.stepLineWidth) / 2,
                ),
                color: AppColors.cardOutline,
              ),
            Row(
              spacing: AppSpacing.medium,
              children: [
                AnimatedOpacity(
                  duration: AppMotion.of(context, AppMotion.standard),
                  opacity: isDone ? 1 : AppMotion.waitingOpacity,
                  child: StepTile(icon),
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          spacing: AppSpacing.small,
                          children: [
                            Text(title, style: AppTypography.time),
                            _StepStatus(isDone: isDone),
                          ],
                        ),
                        if (isDone)
                          detailText
                        else
                          TextShimmer(child: detailText),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class StepTile extends StatelessWidget {
  const StepTile(this.icon, {super.key, this.isAlive = false});

  final IconData icon;

  /// The icon breathes while the AI works.
  final bool isAlive;

  @override
  Widget build(BuildContext context) {
    final picture = Icon(
      icon,
      size: AppSizes.smallIcon,
      color: AppColors.textPrimary,
    );
    return Container(
      width: AppSizes.stepTile,
      height: AppSizes.stepTile,
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppSizes.sendRadius),
      ),
      child: isAlive
          ? LoopBuilder(
              builder: (_, run, child) {
                final breath = math.sin(run * math.pi);
                return Transform.scale(
                  scale: 1 - breath * AppMotion.iconBreath,
                  child: child,
                );
              },
              child: picture,
            )
          : picture,
    );
  }
}

class _StepStatus extends StatelessWidget {
  const _StepStatus({required this.isDone});

  final bool isDone;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: AppSizes.stepIcon,
      child: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.standard),
        switchInCurve: Curves.easeOutBack,
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: isDone
            ? const Icon(
                AppIcons.check,
                size: AppSizes.stepIcon,
                color: AppColors.selection,
              )
            : const AppLoader(),
      ),
    );
  }
}

class TextShimmer extends StatelessWidget {
  const TextShimmer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LoopBuilder(
      builder: (_, sweep, child) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment(sweep * 4 - 3, 0),
          end: Alignment(sweep * 4 - 1, 0),
          colors: const [
            AppColors.textSecondary,
            AppColors.textPrimary,
            AppColors.textSecondary,
          ],
        ).createShader(bounds),
        child: child,
      ),
      child: child,
    );
  }
}

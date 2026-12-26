import 'dart:ui';

import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';

class PromptBubble extends StatelessWidget {
  const PromptBubble({super.key, required this.prompt, required this.from});

  final String prompt;

  final Rect from;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => TweenAnimationBuilder(
        tween: Tween<double>(begin: 0, end: 1),
        duration: AppMotion.of(context, AppMotion.bubble),
        curve: AppMotion.settle,
        builder: (context, progress, child) => Stack(
          children: [
            Positioned(
              top: lerpDouble(from.top, AppSpacing.medium, progress),
              right: lerpDouble(
                constraints.maxWidth - from.right,
                AppSpacing.medium,
                progress,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: from.width * (1 - progress),
                  maxWidth: lerpDouble(
                    from.width,
                    constraints.maxWidth * AppSizes.bubbleMaxShare,
                    progress,
                  )!,
                  minHeight: from.height * (1 - progress),
                ),
                child: child,
              ),
            ),
          ],
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.medium),
            child: Text(
              prompt,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
      ),
    );
  }
}

class PromptSteps extends StatelessWidget {
  const PromptSteps({super.key, required this.status, required this.result});

  final PromptStatus status;
  final String result;

  @override
  Widget build(BuildContext context) {
    final PromptStatus(:phase, :uploadProgress) = status;
    final isUploading = phase == PromptPhase.uploading;
    final isDone = phase == PromptPhase.done;
    return ColoredBox(
      color: AppColors.previewShade,
      child: Align(
        alignment: Alignment.bottomLeft,
        child: SingleChildScrollView(
          reverse: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: SettleSize(
            duration: AppMotion.standard,
            alignment: Alignment.topLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Step(
                  icon: AppIcons.film,
                  title: 'Footage',
                  detail: switch (uploadProgress) {
                    _ when !isUploading => 'Gemini has your video',
                    0 => 'Opening your video',
                    >= 1 => 'Getting your video ready',
                    _ =>
                      'Sending your video ${(uploadProgress * 100).floor()}%',
                  },
                  isDone: !isUploading,
                ),
                if (!isUploading)
                  _Step(
                    icon: AppIcons.search,
                    title: 'Request',
                    detail: switch (phase) {
                      PromptPhase.done => 'Found what you described',
                      PromptPhase.fixing =>
                        'That cut did not fit, trying again',
                      _ => 'Finding what you described',
                    },
                    isDone: isDone,
                  ),
                if (isDone)
                  _Step(
                    icon: AppIcons.scissors,
                    title: 'Cut',
                    detail: result,
                    isDone: true,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.icon,
    required this.title,
    required this.detail,
    required this.isDone,
  });

  final IconData icon;
  final String title;
  final String detail;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final detailText = Text(detail, style: textTheme.titleMedium);
    return FocusIn(
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.medium),
        child: Row(
          children: [
            AnimatedOpacity(
              duration: AppMotion.of(context, AppMotion.standard),
              opacity: isDone ? 1 : AppMotion.waitingOpacity,
              child: Container(
                width: AppSizes.stepTile,
                height: AppSizes.stepTile,
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(AppSizes.sendRadius),
                ),
                child: Icon(
                  icon,
                  size: AppSizes.smallIcon,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(title, style: textTheme.labelMedium),
                        const SizedBox(width: AppSpacing.small),
                        _StepStatus(isDone: isDone),
                      ],
                    ),
                    if (isDone) detailText else TextShimmer(child: detailText),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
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

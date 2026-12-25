import 'dart:ui';

import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../app_loader.dart';
import '../focus_blur.dart';
import '../settle_size.dart';

enum PromptPhase { reading, finding, done }

/// The sent prompt. It starts as the composer and shrinks into a bubble in the
/// top right corner.
class PromptBubble extends StatelessWidget {
  const PromptBubble({super.key, required this.prompt, required this.from});

  final String prompt;

  /// Where the composer was, inside the space this widget fills.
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

/// Lists only work that really happens, each step when it starts.
class PromptSteps extends StatelessWidget {
  const PromptSteps({
    super.key,
    required this.phase,
    required this.readFrames,
    required this.totalFrames,
    required this.result,
  });

  final PromptPhase phase;
  final int readFrames;
  final int totalFrames;

  /// What the trim became, for the last step.
  final String result;

  @override
  Widget build(BuildContext context) {
    final isReading = phase == PromptPhase.reading;
    final isDone = phase == PromptPhase.done;
    return ColoredBox(
      color: AppColors.previewShade,
      child: Align(
        alignment: Alignment.bottomLeft,
        // The space is short for a moment while the keyboard closes.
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
                  icon: Icons.movie_outlined,
                  title: 'Footage',
                  detail: isReading
                      ? 'Reading frame ${readFrames + 1} of $totalFrames'
                      : 'Read $totalFrames frames',
                  isDone: !isReading,
                ),
                if (!isReading)
                  _Step(
                    icon: Icons.search,
                    title: 'Request',
                    detail: isDone
                        ? 'Found the part you described'
                        : 'Finding the part you described',
                    isDone: isDone,
                  ),
                if (isDone)
                  _Step(
                    icon: Icons.content_cut,
                    title: 'Trim',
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

/// Rises into focus, then turns bright with a tick when its work is done.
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
                Icons.check,
                size: AppSizes.stepIcon,
                color: AppColors.selection,
              )
            : const AppLoader(),
      ),
    );
  }
}

/// A soft light that moves across text while its work is running.
class TextShimmer extends StatefulWidget {
  const TextShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<TextShimmer> createState() => _TextShimmerState();
}

class _TextShimmerState extends State<TextShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: AppMotion.shimmer,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _sweep.reset();
    } else if (!_sweep.isAnimating) {
      _sweep.repeat();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _sweep,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment(_sweep.value * 4 - 3, 0),
          end: Alignment(_sweep.value * 4 - 1, 0),
          colors: const [
            AppColors.textSecondary,
            AppColors.textPrimary,
            AppColors.textSecondary,
          ],
        ).createShader(bounds),
        child: child,
      ),
      child: widget.child,
    );
  }
}

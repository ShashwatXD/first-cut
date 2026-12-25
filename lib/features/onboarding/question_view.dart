import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../widgets/widgets.dart';

class QuestionView<T> extends StatelessWidget {
  const QuestionView({
    super.key,
    required this.intro,
    required this.question,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.iconOf,
    required this.onPick,
    required this.footer,
    this.isIntroOnly = false,
  });

  final String intro;
  final String question;
  final List<T> options;
  final T? selected;
  final String Function(T option) labelOf;
  final IconData Function(T option) iconOf;
  final ValueChanged<T> onPick;
  final Widget footer;
  final bool isIntroOnly;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FocusIn(
            child: AnimatedDefaultTextStyle(
              duration: AppMotion.of(context, AppMotion.entrance),
              curve: AppMotion.settle,
              textAlign: TextAlign.center,
              style: isIntroOnly ? AppTypography.title : AppTypography.intro,
              child: Text(intro),
            ),
          ),
          SettleSize(
            duration: AppMotion.entrance,
            clipBehavior: Clip.none,
            child: isIntroOnly
                ? const SizedBox(width: double.infinity)
                : _answers(context),
          ),
        ],
      ),
    );
  }

  Widget _answers(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: AppSpacing.small),
        FocusIn(
          child: Text(
            question,
            style: Theme.of(context).textTheme.headlineLarge,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.small,
          runSpacing: AppSpacing.small,
          children: [
            for (final (index, option) in options.indexed)
              FocusIn(
                key: ValueKey(option),
                order: index / options.length,
                child: TapChip(
                  label: labelOf(option),
                  icon: iconOf(option),
                  isPicked: option == selected,
                  onTap: () => onPick(option),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.medium),
        FocusIn(order: 1, child: footer),
      ],
    );
  }
}

class AnswerLine extends StatelessWidget {
  const AnswerLine({super.key, required this.isRunning});

  final bool isRunning;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isRunning ? 1 : 0,
      child: SizedBox(
        width: AppSizes.answerLineWidth,
        child: TweenAnimationBuilder(
          key: ValueKey(isRunning),
          tween: Tween<double>(begin: 0, end: isRunning ? 1 : 0),
          duration: AppMotion.of(context, AppMotion.answerHold),
          builder: (context, progress, _) => LinearProgressIndicator(
            value: progress,
            minHeight: AppSizes.answerLineHeight,
            color: AppColors.textSecondary,
            backgroundColor: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSizes.answerLineHeight),
          ),
        ),
      ),
    );
  }
}

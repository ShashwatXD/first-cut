import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../widgets/widgets.dart';

class PromptComposer extends StatelessWidget {
  const PromptComposer({
    super.key,
    required this.field,
    required this.hint,
    required this.isWorking,
    required this.onSend,
    required this.onStop,
    this.trailing,
  });

  final TextEditingController field;
  final String hint;
  final bool isWorking;

  final VoidCallback? onSend;
  final VoidCallback onStop;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        side: const BorderSide(color: AppColors.outline),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.small),
            child: Row(
              children: [
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: PromptField(
                    controller: field,
                    hint: hint,
                    isEnabled: !isWorking,
                    onSend: onSend,
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                if (trailing case final trailing?) ...[
                  trailing,
                  const SizedBox(width: AppSpacing.small),
                ],
                if (isWorking)
                  SquareIconButton(
                    icon: AppIcons.stop,
                    label: 'Stop',
                    onTap: onStop,
                  )
                else
                  ValueListenableBuilder(
                    valueListenable: field,
                    builder: (context, value, _) => SquareIconButton.send(
                      isWorking: false,
                      onTap: value.text.trim().isEmpty ? null : onSend,
                    ),
                  ),
              ],
            ),
          ),
          if (isWorking && !MediaQuery.disableAnimationsOf(context))
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: AppSizes.workingLineHeight,
              child: _WorkingLine(),
            ),
        ],
      ),
    );
  }
}

class _WorkingLine extends StatelessWidget {
  const _WorkingLine();

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: AppSizes.workingLineShare,
      child: LoopBuilder(
        duration: AppMotion.workingLine,
        builder: (_, run, light) => FractionalTranslation(
          translation: Offset(
            Curves.easeInOut.transform(run) *
                    (1 + 1 / AppSizes.workingLineShare) -
                1,
            0,
          ),
          child: light,
        ),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                AppColors.textPrimary,
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

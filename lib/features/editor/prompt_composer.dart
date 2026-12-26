import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../widgets/widgets.dart';
import 'editor_ui_constants.dart';

class PromptComposer extends StatelessWidget {
  const PromptComposer({
    super.key,
    required this.field,
    required this.hint,
    required this.isWorking,
    required this.onSend,
    required this.onStop,
    this.clipLabel,
    this.onRemoveClip,
  });

  final TextEditingController field;
  final String hint;
  final bool isWorking;

  final VoidCallback? onSend;
  final VoidCallback onStop;

  /// The clip that the prompt is about. Nothing means the whole video.
  final String? clipLabel;
  final VoidCallback? onRemoveClip;

  @override
  Widget build(BuildContext context) {
    final clipLabel = this.clipLabel;
    // The send button belongs to the field, so tapping it is not a tap outside.
    return TextFieldTapRegion(
      child: Material(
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.small,
                children: [
                  if (clipLabel != null)
                    RemovableChip(
                      leading: const Icon(
                        AppIcons.film,
                        size: AppSizes.stepIcon,
                        color: AppColors.textPrimary,
                      ),
                      label: clipLabel,
                      removeLabel: EditorUiConstants.unselectClip,
                      onRemove: isWorking ? null : onRemoveClip,
                    ),
                  Row(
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
                            onTap: value.text.trim().isEmpty ? null : onSend,
                          ),
                        ),
                    ],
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

import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../app_modal.dart';
import '../editor/prompt_constants.dart';
import '../footage_frame.dart';
import 'composer_toolbar.dart';
import 'pick_video_tile.dart';
import 'reference_modal.dart';
import 'video_reference.dart';

/// Where the user picks a video and, if they want, says which part to keep.
class WelcomeComposer extends StatelessWidget {
  const WelcomeComposer({
    super.key,
    required this.field,
    required this.breath,
    required this.isPicking,
    required this.reference,
    required this.onReferenceChanged,
    required this.onPick,
  });

  final TextEditingController field;

  /// Goes up by one each time the home screen breathes.
  final int breath;
  final bool isPicking;
  final VideoReference? reference;

  /// Gets null when the user removes the reference.
  final ValueChanged<VideoReference?> onReferenceChanged;
  final VoidCallback onPick;

  Future<void> _addReference(BuildContext context) async {
    final reference = await showAppModal<VideoReference>(
      context,
      builder: (_) => const ReferenceModal(),
    );
    if (reference != null && context.mounted) onReferenceChanged(reference);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSizes.pickTileOverhang),
          child: FootageFrame(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.medium,
                AppSizes.pickTileHeight -
                    AppSizes.pickTileOverhang +
                    AppSpacing.medium,
                AppSpacing.medium,
                AppSpacing.medium,
              ),
              child: Column(
                spacing: AppSpacing.medium,
                children: [
                  _promptInput(context),
                  ValueListenableBuilder(
                    valueListenable: field,
                    builder: (context, prompt, _) => ComposerToolbar(
                      hasPrompt: prompt.text.trim().isNotEmpty,
                      isPicking: isPicking,
                      reference: reference,
                      onAddReference: () => _addReference(context),
                      onRemoveReference: () => onReferenceChanged(null),
                      onSend: onPick,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: AppSpacing.medium,
          child: PickVideoTile(
            isPicking: isPicking,
            breath: breath,
            onPick: onPick,
          ),
        ),
      ],
    );
  }

  Widget _promptInput(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return TextField(
      controller: field,
      minLines: 1,
      maxLines: 4,
      maxLength: PromptConstants.maxLength,
      textInputAction: TextInputAction.done,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w400),
      cursorColor: AppColors.selection,
      decoration: InputDecoration.collapsed(
        hintText: 'Describe the part to keep…',
        hintStyle: textTheme.bodyLarge?.copyWith(color: AppColors.textHint),
      ).copyWith(counterText: ''),
    );
  }
}

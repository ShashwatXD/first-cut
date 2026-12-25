import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'composer_toolbar.dart';
import 'pick_video_tile.dart';
import 'reference_modal.dart';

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

  final int breath;
  final bool isPicking;
  final VideoReference? reference;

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
                  PromptField(
                    controller: field,
                    hint: 'Describe the part to keep…',
                  ),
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
}

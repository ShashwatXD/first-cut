import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'composer_toolbar.dart';
import 'pick_video_tile.dart';
import 'picked_video_tile.dart';
import 'reference_modal.dart';

class WelcomeComposer extends StatelessWidget {
  const WelcomeComposer({
    super.key,
    required this.field,
    required this.breath,
    required this.isPicking,
    required this.videoPath,
    required this.reference,
    required this.onReferenceChanged,
    required this.onPick,
    required this.onRemoveVideo,
    required this.onOpenVideo,
  });

  final TextEditingController field;

  final int breath;
  final bool isPicking;
  final String? videoPath;
  final VideoReference? reference;

  final ValueChanged<VideoReference?> onReferenceChanged;
  final VoidCallback onPick;
  final VoidCallback onRemoveVideo;
  final ValueChanged<String> onOpenVideo;

  Future<void> _addReference(BuildContext context) async {
    final reference = await showAppModal<VideoReference>(
      context,
      builder: (_) => const ReferenceModal(),
    );
    if (reference != null && context.mounted) onReferenceChanged(reference);
  }

  void _send(BuildContext context) {
    final videoPath = this.videoPath;
    if (videoPath != null) return onOpenVideo(videoPath);
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    showMessage(context, FeedbackConstants.videoNeeded);
  }

  @override
  Widget build(BuildContext context) {
    final videoPath = this.videoPath;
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
                      field: field,
                      canSend:
                          videoPath != null ||
                          reference != null ||
                          prompt.text.trim().isNotEmpty,
                      isPicking: isPicking,
                      reference: reference,
                      onAddReference: () => _addReference(context),
                      onRemoveReference: () => onReferenceChanged(null),
                      onSend: () => _send(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: AppSpacing.medium,
          child: Row(
            spacing: AppSpacing.small,
            children: [
              PickVideoTile(
                isPicking: isPicking,
                breath: breath,
                onPick: onPick,
              ),
              if (videoPath != null)
                PickedVideoTile(
                  key: ValueKey(videoPath),
                  videoPath: videoPath,
                  onRemove: onRemoveVideo,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

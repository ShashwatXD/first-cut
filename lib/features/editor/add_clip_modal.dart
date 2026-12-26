import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../widgets/widgets.dart';
import 'editor_ui_constants.dart';
import 'time_text.dart';

/// Gives back true when the user wants to choose a video.
class AddClipModal extends StatelessWidget {
  const AddClipModal({super.key, required this.timeLeft});

  /// How much video the project can still take.
  final Duration timeLeft;

  @override
  Widget build(BuildContext context) {
    return AppModal(
      title: EditorUiConstants.addClip,
      detail: EditorUiConstants.addClipDetail,
      actions: [
        AppButton(
          label: EditorUiConstants.chooseVideo,
          isMain: true,
          onTap: () => Navigator.pop(context, true),
        ),
      ],
      child: Text(
        'Up to ${clockTime(timeLeft)} more fits in this project.',
        style: AppTypography.time,
      ),
    );
  }
}

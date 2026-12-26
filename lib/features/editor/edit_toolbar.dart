import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'editor_ui_constants.dart';
import 'time_text.dart';

class PlaybackBar extends StatelessWidget {
  const PlaybackBar({
    super.key,
    required this.state,
    required this.onPlay,
    required this.onUndo,
    required this.onRedo,
  });

  final EditorState state;
  final VoidCallback onPlay;
  final VoidCallback onUndo;
  final VoidCallback onRedo;

  @override
  Widget build(BuildContext context) {
    final timeline = state.timeline;
    return Row(
      spacing: AppSpacing.small,
      children: [
        ValueListenableBuilder(
          valueListenable: state.video,
          builder: (context, video, _) => SquareIconButton(
            icon: video.isPlaying ? AppIcons.pause : AppIcons.play,
            label: video.isPlaying
                ? EditorUiConstants.pause
                : EditorUiConstants.play,
            onTap: onPlay,
          ),
        ),
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: state.playhead,
            builder: (context, keptTime, _) => Text(
              '${clockTime(keptTime)} / ${clockTime(timeline.length)}',
              style: AppTypography.time,
            ),
          ),
        ),
        SquareIconButton(
          icon: AppIcons.undo,
          label: EditorUiConstants.undo,
          isLit: state.canUndo,
          onTap: state.canUndo ? onUndo : null,
        ),
        SquareIconButton(
          icon: AppIcons.redo,
          label: EditorUiConstants.redo,
          isLit: state.canRedo,
          onTap: state.canRedo ? onRedo : null,
        ),
      ],
    );
  }
}

class EditTools extends StatelessWidget {
  const EditTools({
    super.key,
    required this.onSplit,
    required this.onDelete,
    required this.onEffect,
    required this.onTransition,
  });

  final VoidCallback onSplit;
  final VoidCallback onDelete;
  final VoidCallback onEffect;
  final VoidCallback onTransition;

  @override
  Widget build(BuildContext context) {
    return EdgeFade(
      child: Row(
        spacing: AppSpacing.small,
        children: [
          TapChip(
            icon: AppIcons.split,
            label: EditorUiConstants.split,
            onTap: onSplit,
          ),
          TapChip(
            icon: AppIcons.trash,
            label: EditorUiConstants.delete,
            onTap: onDelete,
          ),
          TapChip(
            icon: AppIcons.palette,
            label: EditorUiConstants.effect,
            onTap: onEffect,
          ),
          TapChip(
            icon: AppIcons.transition,
            label: EditorUiConstants.transition,
            onTap: onTransition,
          ),
        ],
      ),
    );
  }
}

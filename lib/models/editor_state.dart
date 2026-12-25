import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import 'output_resolution.dart';
import 'timeline.dart';
import 'video_edit.dart';

@immutable
class EditorState {
  const EditorState({
    required this.video,
    required this.edit,
    this.undoSteps = const [],
    this.redoSteps = const [],
    this.isFinished = false,
  });

  final VideoPlayerController video;
  final VideoEdit edit;
  final List<VideoEdit> undoSteps;
  final List<VideoEdit> redoSteps;
  final bool isFinished;

  Timeline get timeline => edit.timeline;
  OutputResolution get resolution => edit.resolution;

  bool get canUndo => undoSteps.isNotEmpty && !isFinished;
  bool get canRedo => redoSteps.isNotEmpty && !isFinished;

  EditorState copyWith({
    VideoEdit? edit,
    List<VideoEdit>? undoSteps,
    List<VideoEdit>? redoSteps,
    bool? isFinished,
  }) => EditorState(
    video: video,
    edit: edit ?? this.edit,
    undoSteps: undoSteps ?? this.undoSteps,
    redoSteps: redoSteps ?? this.redoSteps,
    isFinished: isFinished ?? this.isFinished,
  );
}

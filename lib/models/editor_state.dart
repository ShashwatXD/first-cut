import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import 'timeline.dart';

@immutable
class EditorState {
  const EditorState({
    required this.video,
    required this.timeline,
    this.undoSteps = const [],
    this.redoSteps = const [],
    this.isFinished = false,
  });

  final VideoPlayerController video;
  final Timeline timeline;
  final List<Timeline> undoSteps;
  final List<Timeline> redoSteps;
  final bool isFinished;

  bool get canUndo => undoSteps.isNotEmpty && !isFinished;
  bool get canRedo => redoSteps.isNotEmpty && !isFinished;

  EditorState copyWith({
    Timeline? timeline,
    List<Timeline>? undoSteps,
    List<Timeline>? redoSteps,
    bool? isFinished,
  }) => EditorState(
    video: video,
    timeline: timeline ?? this.timeline,
    undoSteps: undoSteps ?? this.undoSteps,
    redoSteps: redoSteps ?? this.redoSteps,
    isFinished: isFinished ?? this.isFinished,
  );
}

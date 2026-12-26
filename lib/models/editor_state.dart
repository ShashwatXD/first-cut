import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import 'time_range.dart';
import 'timeline.dart';
import 'video_edit.dart';

@immutable
class EditorState {
  const EditorState({
    required this.video,
    required this.frameRatio,
    required this.edit,
    required this.playhead,
    this.undoSteps = const [],
    this.redoSteps = const [],
    this.isFinished = false,
  });

  /// The player of the video that is on the screen now.
  final VideoPlayerController video;

  /// Width by height of the finished cut, from the first video.
  final double frameRatio;
  final VideoEdit edit;

  /// Where the finished cut plays now, as a kept time.
  final ValueListenable<Duration> playhead;
  final List<VideoEdit> undoSteps;
  final List<VideoEdit> redoSteps;
  final bool isFinished;

  Timeline get timeline => edit.timeline;

  TimeRange get shownPart =>
      timeline.parts[timeline.locate(playhead.value).index];

  bool get canUndo => undoSteps.isNotEmpty && !isFinished;
  bool get canRedo => redoSteps.isNotEmpty && !isFinished;

  EditorState copyWith({
    VideoPlayerController? video,
    VideoEdit? edit,
    List<VideoEdit>? undoSteps,
    List<VideoEdit>? redoSteps,
    bool? isFinished,
  }) => EditorState(
    video: video ?? this.video,
    frameRatio: frameRatio,
    playhead: playhead,
    edit: edit ?? this.edit,
    undoSteps: undoSteps ?? this.undoSteps,
    redoSteps: redoSteps ?? this.redoSteps,
    isFinished: isFinished ?? this.isFinished,
  );
}

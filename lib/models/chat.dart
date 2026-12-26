import 'package:flutter/foundation.dart';

import 'chat_turn.dart';
import 'time_range.dart';
import 'video_edit.dart';

@immutable
class Chat {
  const Chat({
    required this.videoPath,
    required this.turns,
    required this.parts,
    this.addedVideos = const [],
  });

  Chat.fromJson(Map<String, dynamic> json)
    : videoPath = json['videoPath'] as String,
      turns = [
        if (json['turns'] case final List turns)
          for (final turn in turns)
            ChatTurn.fromJson(turn as Map<String, dynamic>)
        else
          // An older version saved only the prompts.
          for (final prompt in json['prompts'] as List)
            ChatTurn(prompt: prompt as String),
      ],
      parts = [
        for (final part in json['parts'] as List)
          TimeRange.fromJson(part as Map<String, dynamic>),
      ],
      // A project saved by an older version has only one video.
      addedVideos = (json['addedVideos'] as List? ?? const []).cast<String>();

  final String videoPath;
  final List<ChatTurn> turns;
  final List<TimeRange> parts;

  /// The paths of the videos after the first one.
  final List<String> addedVideos;

  /// Nothing until the first prompt.
  String? get title => turns.firstOrNull?.prompt;

  Chat withEdit(VideoEdit edit) => Chat(
    videoPath: videoPath,
    turns: turns,
    parts: edit.timeline.parts,
    addedVideos: [for (final video in edit.timeline.videos.skip(1)) video.path],
  );

  Map<String, Object> toJson() => {
    'videoPath': videoPath,
    'turns': [for (final turn in turns) turn.toJson()],
    'parts': [for (final part in parts) part.toJson()],
    'addedVideos': addedVideos,
  };
}

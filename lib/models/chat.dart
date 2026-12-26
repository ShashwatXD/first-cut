import 'package:flutter/foundation.dart';

import 'time_range.dart';
import 'video_edit.dart';

@immutable
class Chat {
  const Chat({
    required this.videoPath,
    required this.prompts,
    required this.parts,
    this.addedVideos = const [],
  });

  Chat.fromJson(Map<String, dynamic> json)
    : videoPath = json['videoPath'] as String,
      prompts = (json['prompts'] as List).cast<String>(),
      parts = [
        for (final part in json['parts'] as List)
          TimeRange.fromJson(part as Map<String, dynamic>),
      ],
      // A project saved by an older version has only one video.
      addedVideos = (json['addedVideos'] as List? ?? const []).cast<String>();

  final String videoPath;
  final List<String> prompts;
  final List<TimeRange> parts;

  /// The paths of the videos after the first one.
  final List<String> addedVideos;

  /// Nothing until the first prompt.
  String? get title => prompts.firstOrNull;

  Chat withEdit(VideoEdit edit) => Chat(
    videoPath: videoPath,
    prompts: prompts,
    parts: edit.timeline.parts,
    addedVideos: [for (final video in edit.timeline.videos.skip(1)) video.path],
  );

  Map<String, Object> toJson() => {
    'videoPath': videoPath,
    'prompts': prompts,
    'parts': [for (final part in parts) part.toJson()],
    'addedVideos': addedVideos,
  };
}

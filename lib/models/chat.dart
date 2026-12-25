import 'package:flutter/foundation.dart';

import 'time_range.dart';
import 'video_edit.dart';

@immutable
class Chat {
  const Chat({
    required this.videoPath,
    required this.prompts,
    required this.parts,
  });

  Chat.fromJson(Map<String, dynamic> json)
    : videoPath = json['videoPath'] as String,
      prompts = (json['prompts'] as List).cast<String>(),
      parts = [
        for (final part in json['parts'] as List)
          TimeRange.fromJson(part as Map<String, dynamic>),
      ];

  final String videoPath;
  final List<String> prompts;
  final List<TimeRange> parts;

  String get title => prompts.first;

  Chat withEdit(VideoEdit edit) =>
      Chat(videoPath: videoPath, prompts: prompts, parts: edit.timeline.parts);

  Map<String, Object> toJson() => {
    'videoPath': videoPath,
    'prompts': prompts,
    'parts': [for (final part in parts) part.toJson()],
  };
}

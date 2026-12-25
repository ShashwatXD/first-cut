import 'package:flutter/foundation.dart';

import 'output_resolution.dart';
import 'time_range.dart';
import 'video_edit.dart';

@immutable
class Chat {
  const Chat({
    required this.videoPath,
    required this.prompts,
    required this.parts,
    required this.resolution,
  });

  Chat.fromJson(Map<String, dynamic> json)
    : videoPath = json['videoPath'] as String,
      prompts = (json['prompts'] as List).cast<String>(),
      parts = [
        for (final part in json['parts'] as List)
          TimeRange.fromJson(part as Map<String, dynamic>),
      ],
      resolution =
          OutputResolution.fromLabel(json['resolution']) ??
          OutputResolution.standard;

  final String videoPath;
  final List<String> prompts;
  final List<TimeRange> parts;
  final OutputResolution resolution;

  String get title => prompts.first;

  Chat withEdit(VideoEdit edit) => Chat(
    videoPath: videoPath,
    prompts: prompts,
    parts: edit.timeline.parts,
    resolution: edit.resolution,
  );

  Map<String, Object> toJson() => {
    'videoPath': videoPath,
    'prompts': prompts,
    'parts': [for (final part in parts) part.toJson()],
    'resolution': resolution.label,
  };
}

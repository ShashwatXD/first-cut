import 'package:flutter/foundation.dart';

import 'timeline.dart';

@immutable
class VideoEdit {
  const VideoEdit({required this.timeline});

  final Timeline timeline;

  VideoEdit copyWith({Timeline? timeline}) =>
      VideoEdit(timeline: timeline ?? this.timeline);

  @override
  bool operator ==(Object other) =>
      other is VideoEdit && other.timeline == timeline;

  @override
  int get hashCode => timeline.hashCode;
}

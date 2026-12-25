import 'package:flutter/foundation.dart';

import 'output_resolution.dart';
import 'timeline.dart';

@immutable
class VideoEdit {
  const VideoEdit({
    required this.timeline,
    this.resolution = OutputResolution.standard,
  });

  final Timeline timeline;
  final OutputResolution resolution;

  VideoEdit copyWith({Timeline? timeline, OutputResolution? resolution}) =>
      VideoEdit(
        timeline: timeline ?? this.timeline,
        resolution: resolution ?? this.resolution,
      );

  @override
  bool operator ==(Object other) =>
      other is VideoEdit &&
      other.timeline == timeline &&
      other.resolution == resolution;

  @override
  int get hashCode => Object.hash(timeline, resolution);
}

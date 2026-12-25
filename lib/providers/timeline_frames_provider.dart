import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

import '../config/app_config.dart';
import 'editor_constants.dart';

typedef TimelineRequest = ({String videoPath, Duration videoLength});

final timelineFramesProvider = StreamProvider.autoDispose
    .family<List<Uint8List?>, TimelineRequest>((ref, request) async* {
      final frameCount = AppConfig.instance.timelineFrameCount;
      final frames = <Uint8List?>[];
      for (final time in frameTimes(request.videoLength, frameCount)) {
        frames.add(await readFrame(request.videoPath, time));
        yield List.unmodifiable(frames);
      }
    });

List<Duration> frameTimes(Duration videoLength, int count) => [
  for (var index = 0; index < count; index++)
    videoLength * ((index + 0.5) / count),
];

Future<Uint8List?> readFrame(
  String videoPath,
  Duration time, {
  int maxHeight = EditorConstants.frameMaxHeight,
  int quality = EditorConstants.frameQuality,
}) async {
  try {
    return await VideoThumbnail.thumbnailData(
      video: videoPath,
      timeMs: time.inMilliseconds,
      maxHeight: maxHeight,
      imageFormat: ImageFormat.JPEG,
      quality: quality,
    );
  } on PlatformException catch (error) {
    debugPrint('Could not read the frame at $time: $error');
    return null;
  }
}

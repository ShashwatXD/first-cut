import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

import '../config/app_config.dart';
import 'editor_constants.dart';

typedef TimelineRequest = ({String videoPath, Duration videoLength});

/// Emits the list again each time a new frame is ready, so frames can appear
/// one by one. A frame that could not be read is null.
final timelineFramesProvider = StreamProvider.autoDispose
    .family<List<Uint8List?>, TimelineRequest>((ref, request) async* {
      final frameCount = AppConfig.instance.timelineFrameCount;
      final frames = <Uint8List?>[];
      for (final time in frameTimes(request.videoLength, frameCount)) {
        frames.add(await _readFrame(request.videoPath, time));
        yield List.unmodifiable(frames);
      }
    });

/// Times at the middle of [count] equal parts of the video.
List<Duration> frameTimes(Duration videoLength, int count) => [
  for (var index = 0; index < count; index++)
    videoLength * ((index + 0.5) / count),
];

Future<Uint8List?> _readFrame(String videoPath, Duration time) async {
  try {
    return await VideoThumbnail.thumbnailData(
      video: videoPath,
      timeMs: time.inMilliseconds,
      maxHeight: EditorConstants.frameMaxHeight,
      imageFormat: ImageFormat.JPEG,
      quality: EditorConstants.frameQuality,
    );
  } on PlatformException catch (error) {
    debugPrint('Could not read the frame at $time: $error');
    return null;
  }
}

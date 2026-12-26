import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/models.dart';
import '../models/time_range_constants.dart';
import 'export_constants.dart';
import 'export_exception.dart';

/// Runs one export at a time. A new export stops the one before it.
class VideoExporter {
  const VideoExporter();

  static const _channel = MethodChannel(ExportConstants.channel);

  /// The finished video gets the size of the one at [videoPath], which is the
  /// first video of the project.
  Future<ExportedVideo> export(
    String videoPath,
    Timeline timeline, {
    required void Function(double progress) onProgress,
  }) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'progress') onProgress(call.arguments as double);
    });
    try {
      final video = await _channel.invokeMapMethod<String, dynamic>('export', {
        'path': videoPath,
        'parts': [
          for (var index = 0; index < timeline.parts.length; index++)
            _describePart(timeline, index),
        ],
        'coverMs': TimeRangeConstants.transitionHalf.inMilliseconds,
      });
      return ExportedVideo.fromJson(video!);
    } on PlatformException catch (error) {
      throw ExportException(ExportFailure.fromCode(error.code));
    }
  }

  static Map<String, Object> _describePart(Timeline timeline, int index) {
    final part = timeline.parts[index];
    final video = timeline.videoOf(part);
    return {
      'path': video.path,
      'startMs': (part.start - video.start).inMilliseconds,
      'endMs': (part.end - video.start).inMilliseconds,
      'coverIn': timeline.transitionBefore(index).index,
      'coverOut': timeline.transitionBefore(index + 1).index,
      'colors': part.effect.matrix,
    };
  }

  Future<void> cancel() => _channel.invokeMethod('cancel');

  Future<void> saveToGallery(ExportedVideo video) =>
      _channel.invokeMethod('saveToGallery', {'path': video.path});

  /// iPad opens the share sheet next to [origin].
  Future<void> share(ExportedVideo video, {Rect? origin}) =>
      SharePlus.instance.share(
        ShareParams(
          files: [XFile(video.path, mimeType: ExportConstants.videoType)],
          sharePositionOrigin: origin,
        ),
      );
}

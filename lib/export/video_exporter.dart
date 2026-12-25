import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/models.dart';
import 'export_constants.dart';
import 'export_exception.dart';

/// Runs one export at a time. A new export stops the one before it.
class VideoExporter {
  const VideoExporter();

  static const _channel = MethodChannel(ExportConstants.channel);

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
          for (final part in timeline.parts)
            {
              'startMs': part.start.inMilliseconds,
              'endMs': part.end.inMilliseconds,
            },
        ],
      });
      return ExportedVideo.fromJson(video!);
    } on PlatformException catch (error) {
      throw ExportException(ExportFailure.fromCode(error.code));
    }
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

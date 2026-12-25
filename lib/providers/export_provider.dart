import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../export/video_exporter.dart';
import '../models/models.dart';

export '../export/video_exporter.dart';

final videoExporterProvider = Provider<VideoExporter>(
  (ref) => const VideoExporter(),
);

final exportProvider = NotifierProvider.autoDispose
    .family<ExportController, ExportStatus, String>(ExportController.new);

class ExportController extends Notifier<ExportStatus> {
  ExportController(this.videoPath);

  final String videoPath;

  int _run = 0;
  bool _isRunning = false;

  @override
  ExportStatus build() {
    final exporter = ref.watch(videoExporterProvider);
    ref.onDispose(() => unawaited(_stop(exporter)));
    return const ExportIdle();
  }

  Future<void> start(Timeline timeline) async {
    final run = ++_run;
    bool isActive() => ref.mounted && run == _run;

    _isRunning = true;
    state = const ExportRunning(0);
    try {
      final video = await ref
          .read(videoExporterProvider)
          .export(
            videoPath,
            timeline,
            onProgress: (progress) {
              if (isActive()) state = ExportRunning(progress);
            },
          );
      if (isActive()) _finish(ExportDone(video));
    } on Object catch (error) {
      if (isActive()) _finish(ExportFailed(error));
    }
  }

  void cancel() {
    _run++;
    unawaited(_stop(ref.read(videoExporterProvider)));
    _finish(const ExportIdle());
  }

  void _finish(ExportStatus status) {
    _isRunning = false;
    state = status;
  }

  Future<void> _stop(VideoExporter exporter) async {
    if (_isRunning) await exporter.cancel();
  }
}

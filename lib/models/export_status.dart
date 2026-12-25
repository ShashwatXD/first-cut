import 'exported_video.dart';

sealed class ExportStatus {
  const ExportStatus();
}

class ExportIdle extends ExportStatus {
  const ExportIdle();
}

class ExportRunning extends ExportStatus {
  const ExportRunning(this.progress);

  final double progress;
}

class ExportDone extends ExportStatus {
  const ExportDone(this.video);

  final ExportedVideo video;
}

class ExportFailed extends ExportStatus {
  const ExportFailed(this.error);

  final Object error;
}

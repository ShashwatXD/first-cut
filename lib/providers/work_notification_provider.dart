import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../notifications/work_notifier.dart';
import 'app_lifecycle_provider.dart';
import 'export_provider.dart';
import 'trim_suggestion_provider.dart';

final workNotifierProvider = Provider<WorkNotifier>((ref) => WorkNotifier());

/// Tells the user about an AI edit or a cut while the app is in the background.
final workNotificationProvider = NotifierProvider.autoDispose
    .family<WorkNotificationController, void, String>(
      WorkNotificationController.new,
    );

class WorkNotificationController extends Notifier<void> {
  WorkNotificationController(this.videoPath);

  final String videoPath;

  late WorkNotifier _notifier;
  bool _isWorking = false;
  bool _isInBackground = false;

  @override
  void build() {
    _notifier = ref.watch(workNotifierProvider);
    if (!_notifier.isSupported) return;

    // The app can be closed while its notice is still on the phone.
    unawaited(_notifier.clear());
    ref.listen(
      appLifecycleProvider,
      (_, next) => _onLifecycle(next),
      fireImmediately: true,
    );
    ref.listen(
      trimSuggestionProvider(videoPath),
      (previous, next) => _onWork(_promptNotice(previous), _promptNotice(next)),
    );
    ref.listen(
      exportProvider(videoPath),
      (previous, next) => _onWork(_exportNotice(previous), _exportNotice(next)),
    );
    ref.onDispose(() {
      if (!_isWorking) return;
      unawaited(_notifier.clear());
      unawaited(_notifier.endBackgroundTime());
    });
  }

  void _onWork(WorkNotice? previous, WorkNotice? next) {
    if (previous == next) return;
    _isWorking = next == WorkNotice.processing;
    if (_isWorking) {
      unawaited(_notifier.requestPermission());
      unawaited(_notifier.beginBackgroundTime(_onTimeUp));
    }
    unawaited(_tell(next));
  }

  Future<void> _tell(WorkNotice? notice) async {
    if (_isInBackground) {
      await (notice == null ? _notifier.clear() : _notifier.show(notice));
    }
    // Last, because iOS can stop the app right after this.
    if (!_isWorking) await _notifier.endBackgroundTime();
  }

  void _onLifecycle(AppLifecycleState state) {
    final isInBackground =
        state == AppLifecycleState.hidden || state == AppLifecycleState.paused;
    if (isInBackground == _isInBackground) return;
    _isInBackground = isInBackground;

    if (!isInBackground) unawaited(_notifier.clear());
    if (!_isWorking) return;
    unawaited(
      isInBackground
          ? _notifier.show(WorkNotice.processing)
          : _notifier.beginBackgroundTime(_onTimeUp),
    );
  }

  Future<void> _onTimeUp() async {
    if (_isWorking && _isInBackground) {
      await _notifier.show(WorkNotice.outOfTime);
    }
  }
}

WorkNotice? _promptNotice(PromptStatus? status) => switch (status?.phase) {
  PromptPhase.uploading ||
  PromptPhase.finding ||
  PromptPhase.fixing => WorkNotice.processing,
  PromptPhase.done => WorkNotice.done,
  PromptPhase.failed => WorkNotice.failed,
  PromptPhase.idle || null => null,
};

WorkNotice? _exportNotice(ExportStatus? status) => switch (status) {
  ExportRunning() => WorkNotice.processing,
  ExportDone() => WorkNotice.done,
  ExportFailed() => WorkNotice.failed,
  ExportIdle() || null => null,
};

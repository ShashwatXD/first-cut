import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/models.dart';
import 'notification_constants.dart';

/// Shows the work notice, and asks iOS for time to work in the background.
/// A failure here is only logged, because it must not stop the work itself.
class WorkNotifier {
  WorkNotifier();

  static const _background = MethodChannel(
    NotificationConstants.backgroundChannel,
  );

  final _plugin = FlutterLocalNotificationsPlugin();

  late final Future<void> _ready = _plugin.initialize(
    settings: const InitializationSettings(
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestSoundPermission: false,
        requestBadgePermission: false,
        defaultPresentAlert: false,
        defaultPresentBadge: false,
        defaultPresentBanner: false,
        defaultPresentList: false,
      ),
    ),
  );

  bool get isSupported => defaultTargetPlatform == TargetPlatform.iOS;

  /// iOS asks the user only the first time.
  Future<void> requestPermission() => _logFailure(() async {
    await _ready;
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
  });

  Future<void> show(WorkNotice notice) => _logFailure(() async {
    final (title, body) = _textOf(notice);
    await _ready;
    await _plugin.show(
      id: NotificationConstants.workId,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        iOS: DarwinNotificationDetails(
          presentSound: notice != WorkNotice.processing,
        ),
      ),
    );
  });

  Future<void> clear() => _logFailure(() async {
    await _ready;
    await _plugin.cancel(id: NotificationConstants.workId);
  });

  /// iOS stops the app soon after [onTimeUp] is done.
  Future<void> beginBackgroundTime(Future<void> Function() onTimeUp) =>
      _logFailure(() async {
        _background.setMethodCallHandler((call) async {
          if (call.method == NotificationConstants.timeUpMethod) {
            await onTimeUp();
          }
        });
        await _background.invokeMethod<void>(NotificationConstants.beginMethod);
      });

  Future<void> endBackgroundTime() => _logFailure(
    () => _background.invokeMethod<void>(NotificationConstants.endMethod),
  );

  static (String, String) _textOf(WorkNotice notice) => switch (notice) {
    WorkNotice.processing => (
      NotificationConstants.processingTitle,
      NotificationConstants.processingBody,
    ),
    WorkNotice.done => (
      NotificationConstants.doneTitle,
      NotificationConstants.doneBody,
    ),
    WorkNotice.failed => (
      NotificationConstants.failedTitle,
      NotificationConstants.failedBody,
    ),
    WorkNotice.outOfTime => (
      NotificationConstants.outOfTimeTitle,
      NotificationConstants.outOfTimeBody,
    ),
  };

  static Future<void> _logFailure(Future<void> Function() action) async {
    try {
      await action();
    } on Exception catch (error) {
      debugPrint('The work notification failed: $error');
    }
  }
}

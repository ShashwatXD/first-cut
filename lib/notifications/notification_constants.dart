abstract final class NotificationConstants {
  /// One id, so a new notice replaces the one before it.
  static const workId = 1;

  static const backgroundChannel = 'first_cut/background_time';
  static const beginMethod = 'begin';
  static const endMethod = 'end';
  static const timeUpMethod = 'timeUp';

  static const processingTitle = 'Making your cut';
  static const processingBody = 'You can keep using your phone.';
  static const doneTitle = 'Your cut is ready';
  static const doneBody = 'Open First Cut to see it.';
  static const failedTitle = 'Your cut did not finish';
  static const failedBody = 'Open First Cut to try again.';
  static const outOfTimeTitle = 'Your cut is waiting';
  static const outOfTimeBody = 'Open First Cut to finish it.';
}

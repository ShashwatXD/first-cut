typedef NotificationTopic = ({String title, String detail});

abstract final class SettingsConstants {
  static const clearData = 'Clear data';
  static const clearDataQuestion = 'Clear all data?';
  static const clearDataWarning =
      'This logs you out and removes your Gemini key and everything else the '
      'app saved. You cannot undo this.';
  static const clearDataDone = 'Data cleared';
  static const cancel = 'Cancel';

  static const List<NotificationTopic> notificationTopics = [
    (title: 'Getting started', detail: 'Short tips for your first cuts'),
    (title: 'Reminders', detail: 'When a cut is waiting for you'),
    (title: 'New features', detail: 'What changed in First Cut'),
    (title: 'Milestones', detail: 'Your first cut, your tenth cut'),
    (title: 'Billing', detail: 'Changes to your plan and payments'),
    (title: 'Offers', detail: 'Discounts and special plans'),
  ];

  /// Made up, to show the chart until the app counts cuts.
  static const Map<String, List<int>> sampleCuts = {
    'Week': [2, 4, 1, 5, 3, 7, 4],
    'Month': [9, 14, 6, 17],
    '90 days': [21, 34, 46],
  };
}

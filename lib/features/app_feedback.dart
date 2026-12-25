import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'feedback_constants.dart';
import 'top_message.dart';

export 'top_message.dart';

/// For buttons whose feature does not exist yet.
void showComingSoon(BuildContext context) {
  HapticFeedback.selectionClick();
  showMessage(context, FeedbackConstants.comingSoon);
}

/// Runs a storage action and tells the user how it went. True if it worked.
Future<bool> runAndReport(
  BuildContext context,
  Future<void> Function() action, {
  required String doneMessage,
}) async {
  var isDone = true;
  try {
    await action();
  } on PlatformException {
    isDone = false;
  }
  if (!context.mounted) return isDone;
  FocusScope.of(context).unfocus();
  HapticFeedback.mediumImpact();
  showMessage(context, isDone ? doneMessage : FeedbackConstants.storageFailed);
  return isDone;
}

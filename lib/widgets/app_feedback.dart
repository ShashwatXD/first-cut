import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'feedback_constants.dart';
import 'keyboard.dart';
import 'top_message.dart';

void showComingSoon(BuildContext context) {
  HapticFeedback.selectionClick();
  showMessage(context, FeedbackConstants.comingSoon);
}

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
  hideKeyboard();
  HapticFeedback.mediumImpact();
  showMessage(context, isDone ? doneMessage : FeedbackConstants.storageFailed);
  return isDone;
}

import 'package:flutter/foundation.dart';

import 'tool_call.dart';
import 'video_edit.dart';

@immutable
class EditAnswer {
  const EditAnswer({
    required this.edit,
    this.calls = const [],
    this.reason = '',
    this.suggestions = const [],
  });

  final VideoEdit edit;

  /// The edits that the AI asked for. Nothing if it only answered.
  final List<ToolCall> calls;
  final String reason;

  /// Short requests that the user can send next with one tap.
  final List<String> suggestions;

  bool get isReply => calls.isEmpty;
}

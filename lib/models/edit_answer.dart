import 'package:flutter/foundation.dart';

import 'timeline.dart';
import 'tool_call.dart';
import 'video_edit.dart';

@immutable
class EditAnswer {
  const EditAnswer({
    required this.edit,
    this.calls = const [],
    this.explanation = '',
    this.reply = '',
    this.suggestions = const [],
  });

  final VideoEdit edit;

  /// The edits that the AI asked for. Nothing if it only answered.
  final List<ToolCall> calls;
  final String explanation;
  final String reply;

  /// Short requests that the user can send next with one tap.
  final List<String> suggestions;

  bool get isReply => calls.isEmpty;

  /// The words that the user sees.
  String get reason => isReply ? reply : explanation;

  EditAnswer withTimeline(Timeline timeline) =>
      copyWith(edit: edit.copyWith(timeline: timeline));

  EditAnswer copyWith({
    VideoEdit? edit,
    List<ToolCall>? calls,
    String? explanation,
    String? reply,
    List<String>? suggestions,
  }) => EditAnswer(
    edit: edit ?? this.edit,
    calls: calls ?? this.calls,
    explanation: explanation ?? this.explanation,
    reply: reply ?? this.reply,
    suggestions: suggestions ?? this.suggestions,
  );
}

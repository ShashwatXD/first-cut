import 'package:flutter/foundation.dart';

import 'tool_call.dart';

/// One request of the user, and what the AI did and said.
@immutable
class ChatTurn {
  const ChatTurn({
    required this.prompt,
    this.reply = '',
    this.calls = const [],
    this.clipCount = 0,
    this.length = Duration.zero,
  });

  ChatTurn.fromJson(Map<String, dynamic> json)
    : prompt = json['prompt'] as String,
      reply = json['reply'] as String,
      calls = [
        for (final call in json['calls'] as List)
          ToolCall.fromJson(call as Map<String, dynamic>),
      ],
      clipCount = json['clipCount'] as int,
      length = Duration(milliseconds: json['lengthMs'] as int);

  final String prompt;
  final String reply;

  /// The edits. Nothing if the AI only answered.
  final List<ToolCall> calls;

  /// The cut right after this turn.
  final int clipCount;
  final Duration length;

  Map<String, Object> toJson() => {
    'prompt': prompt,
    'reply': reply,
    'calls': [for (final call in calls) call.toJson()],
    'clipCount': clipCount,
    'lengthMs': length.inMilliseconds,
  };
}

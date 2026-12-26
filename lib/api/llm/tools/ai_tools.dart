import '../../../models/models.dart';
import 'tool_constants.dart';

class AiTool {
  const AiTool({
    required this.name,
    required this.description,
    required this.parameters,
    required this.run,
    this.changesCut = false,
  });

  final String name;
  final String description;
  final Map<String, Object> parameters;

  /// Adds what this call does to the answer so far.
  final EditAnswer Function(EditAnswer answer, Map<String, dynamic> arguments)
  run;
  final bool changesCut;

  Map<String, Object> toJson() => {
    'type': 'function',
    'name': name,
    'description': description,
    'parameters': parameters,
  };
}

/// Everything that Gemini can call. A new tool is added here and nowhere else.
final List<AiTool> aiTools = [
  AiTool(
    name: ToolConstants.keepParts,
    description: ToolConstants.keepPartsDescription,
    parameters: ToolConstants.timeRangesSchema,
    changesCut: true,
    run: _keepParts,
  ),
  const AiTool(
    name: ToolConstants.removePart,
    description: ToolConstants.removePartDescription,
    parameters: ToolConstants.timeRangeSchema,
    changesCut: true,
    run: _removePart,
  ),
  const AiTool(
    name: ToolConstants.explainEdit,
    description: ToolConstants.explainEditDescription,
    parameters: ToolConstants.explanationSchema,
    run: _explainEdit,
  ),
  const AiTool(
    name: ToolConstants.reply,
    description: ToolConstants.replyDescription,
    parameters: ToolConstants.replySchema,
    run: _reply,
  ),
];

EditAnswer _keepParts(EditAnswer answer, Map<String, dynamic> arguments) {
  final timeline = answer.edit.timeline;
  final parts = arguments[ToolConstants.parts] as List;
  if (parts.length > ToolConstants.maxParts) {
    throw const InvalidEditException('There are too many parts.');
  }
  return answer.withTimeline(
    timeline.keepParts([
      for (final part in parts)
        _readPart(timeline, part as Map<String, dynamic>),
    ]),
  );
}

EditAnswer _removePart(EditAnswer answer, Map<String, dynamic> arguments) {
  final timeline = answer.edit.timeline;
  return answer.withTimeline(
    timeline.removePart(_readPart(timeline, arguments)),
  );
}

/// A bad explanation is left out, because the edit itself is still good.
EditAnswer _explainEdit(EditAnswer answer, Map<String, dynamic> arguments) {
  final suggestions = arguments[ToolConstants.suggestions];
  return answer.copyWith(
    explanation: _readText(
      arguments[ToolConstants.reason],
      ToolConstants.maxReasonLength,
    ),
    suggestions: [
      if (suggestions is List)
        for (final suggestion
            in suggestions
                .whereType<String>()
                .where((suggestion) => suggestion.trim().isNotEmpty)
                .take(ToolConstants.maxSuggestions))
          cleanText(suggestion, ToolConstants.maxSuggestionLength),
    ],
  );
}

EditAnswer _reply(EditAnswer answer, Map<String, dynamic> arguments) =>
    answer.copyWith(
      reply: _readText(
        arguments[ToolConstants.text],
        ToolConstants.maxReplyLength,
      ),
    );

String _readText(Object? value, int maxLength) =>
    value is String ? cleanText(value, maxLength) : '';

TimeRange _readPart(Timeline timeline, Map<String, dynamic> json) {
  final number = json[ToolConstants.video] as num?;
  if (number == null && timeline.videos.length > 1) {
    throw const InvalidEditException('Say which video each part is from.');
  }
  return timeline.partOfVideo(number?.toInt() ?? 1, TimeRange.fromJson(json));
}

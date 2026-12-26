import '../models/models.dart';
import 'editor_tool_constants.dart';

/// Changes nothing. It carries the words that go with an edit.
abstract final class ExplainEditTool {
  static const Map<String, Object> json = {
    'type': 'function',
    'name': EditorToolConstants.explainEdit,
    'description': EditorToolConstants.explainEditDescription,
    'parameters': EditorToolConstants.explanationSchema,
  };

  static bool isCalledBy(ToolCall call) =>
      call.name == EditorToolConstants.explainEdit;

  /// A bad explanation is left out, because the edit itself is still good.
  static EditAnswer answer(
    VideoEdit edit,
    List<ToolCall> edits,
    Iterable<ToolCall> explanations,
  ) {
    final arguments = explanations.firstOrNull?.arguments ?? const {};
    final reason = arguments[EditorToolConstants.reason];
    final suggestions = arguments[EditorToolConstants.suggestions];
    return EditAnswer(
      edit: edit,
      calls: edits,
      reason: reason is String
          ? cleanText(reason, EditorToolConstants.maxReasonLength)
          : '',
      suggestions: [
        if (suggestions is List)
          for (final suggestion
              in suggestions
                  .whereType<String>()
                  .where((suggestion) => suggestion.trim().isNotEmpty)
                  .take(EditorToolConstants.maxSuggestions))
            cleanText(suggestion, EditorToolConstants.maxSuggestionLength),
      ],
    );
  }
}

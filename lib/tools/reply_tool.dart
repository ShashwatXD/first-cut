import '../models/models.dart';
import 'editor_tool_constants.dart';

/// Changes nothing. It lets the AI answer a question or say why it cannot
/// make an edit.
abstract final class ReplyTool {
  static const Map<String, Object> json = {
    'type': 'function',
    'name': EditorToolConstants.reply,
    'description': EditorToolConstants.replyDescription,
    'parameters': EditorToolConstants.replySchema,
  };

  static bool isCalledBy(ToolCall call) =>
      call.name == EditorToolConstants.reply;

  /// Empty if there is no usable reply.
  static String read(Iterable<ToolCall> replies) {
    final text = replies.firstOrNull?.arguments[EditorToolConstants.text];
    return text is String
        ? cleanText(text, EditorToolConstants.maxReplyLength)
        : '';
  }
}

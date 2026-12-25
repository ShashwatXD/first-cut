import '../models/models.dart';
import 'editor_tool.dart';
import 'editor_tool_constants.dart';

class ToolHandler {
  const ToolHandler(this.tools);

  final List<EditorTool> tools;

  VideoEdit run(VideoEdit edit, List<ToolCall> calls) {
    if (calls.length > EditorToolConstants.maxCalls) {
      throw const ToolCallException('There are too many tool calls.');
    }
    return calls.fold(edit, _runOne);
  }

  VideoEdit _runOne(VideoEdit edit, ToolCall call) {
    for (final tool in tools) {
      if (tool.name != call.name) continue;
      try {
        return tool.run(edit, call.arguments);
      } on InvalidEditException catch (error) {
        throw ToolCallException(error.reason);
      } on Object {
        throw ToolCallException('${call.name} got the wrong arguments.');
      }
    }
    throw ToolCallException('There is no tool named ${call.name}.');
  }
}

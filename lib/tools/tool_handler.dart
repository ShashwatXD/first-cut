import '../models/models.dart';
import 'editor_tool.dart';

class ToolHandler {
  const ToolHandler(this.tools);

  final List<EditorTool> tools;

  Timeline run(Timeline timeline, List<ToolCall> calls) =>
      calls.fold(timeline, _runOne);

  Timeline _runOne(Timeline timeline, ToolCall call) {
    for (final tool in tools) {
      if (tool.name != call.name) continue;
      try {
        return tool.run(timeline, call.arguments);
      } on InvalidEditException catch (error) {
        throw ToolCallException(error.reason);
      } on Object {
        throw ToolCallException('${call.name} got the wrong arguments.');
      }
    }
    throw ToolCallException('There is no tool named ${call.name}.');
  }
}

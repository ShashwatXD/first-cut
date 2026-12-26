import '../../../models/models.dart';
import '../../api_exception.dart';
import 'ai_tools.dart';
import 'tool_constants.dart';

/// Runs the tools that Gemini called, in order.
abstract final class ToolHandler {
  static EditAnswer run(VideoEdit edit, List<ToolCall> calls) {
    var answer = EditAnswer(edit: edit);
    for (final call in calls) {
      answer = _runOne(answer, call);
    }
    if (answer.isReply && answer.reply.isEmpty) {
      throw const ApiException(ApiFailure.noMatch);
    }
    return answer;
  }

  static EditAnswer _runOne(EditAnswer answer, ToolCall call) {
    final tool = aiTools.where((tool) => tool.name == call.name).firstOrNull;
    if (tool == null) {
      throw ToolCallException('There is no tool named ${call.name}.');
    }
    if (tool.changesCut && answer.calls.length == ToolConstants.maxCalls) {
      throw const ToolCallException('There are too many tool calls.');
    }
    try {
      final result = tool.run(answer, call.arguments);
      return tool.changesCut
          ? result.copyWith(calls: [...answer.calls, call])
          : result;
    } on InvalidEditException catch (error) {
      throw ToolCallException(error.reason);
    } on Object {
      throw ToolCallException('${call.name} got the wrong arguments.');
    }
  }
}

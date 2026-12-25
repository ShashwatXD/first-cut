import '../../models/models.dart';
import '../api_exception.dart';
import 'llm_constants.dart';
import 'llm_service.dart';

class LlmRepo {
  const LlmRepo(this._service, {required this.model});

  final LlmService _service;
  final String model;

  Future<T> requestEdit<T>({
    required String apiKey,
    required EditRequest request,
    required List<Map<String, Object>> tools,
    required T Function(List<ToolCall> calls) runTools,
  }) async {
    final conversation = <Map<String, dynamic>>[request.toJson()];

    for (var attempt = 0; attempt < LlmConstants.maxAttempts; attempt++) {
      final response = await _service.generate(
        apiKey: apiKey,
        body: {
          'model': model,
          'store': false,
          'system_instruction': LlmConstants.editInstruction,
          'input': conversation,
          'tools': tools,
        },
      );
      final steps = _readSteps(response);
      final calls = _readToolCalls(steps);
      if (calls.isEmpty) throw const ApiException(ApiFailure.noMatch);

      try {
        return runTools(calls);
      } on ToolCallException catch (error) {
        conversation.addAll([
          ...steps,
          for (final call in calls)
            call.toResultJson('Nothing was changed. ${error.reason}'),
        ]);
      }
    }
    throw const ApiException(ApiFailure.badResponse);
  }

  List<Map<String, dynamic>> _readSteps(Map<String, dynamic> response) {
    final steps = response['steps'];
    if (steps is! List || steps.isEmpty) {
      throw const ApiException(ApiFailure.badResponse);
    }
    return steps.cast<Map<String, dynamic>>();
  }

  List<ToolCall> _readToolCalls(List<Map<String, dynamic>> steps) {
    try {
      return [
        for (final step in steps)
          if (step['type'] == LlmConstants.toolCallStep)
            ToolCall.fromJson(step),
      ];
    } on Object {
      throw const ApiException(ApiFailure.badResponse);
    }
  }
}

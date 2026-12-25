import '../../models/models.dart';
import '../api_exception.dart';
import 'llm_constants.dart';
import 'llm_errors.dart';
import 'llm_service.dart';

class LlmRepo {
  const LlmRepo(this._service, {required this.model, required this.smallModel});

  final LlmService _service;
  final String model;
  final String smallModel;

  Future<T> requestEdit<T>({
    required String apiKey,
    required EditRequest request,
    required List<Map<String, Object>> tools,
    required T Function(List<ToolCall> calls) runTools,
    required void Function(TokenUsage usage) onUsage,
    void Function()? onRetry,
    Future<void>? cancelled,
  }) async {
    final conversation = <Map<String, dynamic>>[request.toJson()];

    for (var attempt = 0; attempt < LlmConstants.maxAttempts; attempt++) {
      if (attempt > 0) onRetry?.call();
      final steps = await _ask(
        apiKey: apiKey,
        model: model,
        instruction: LlmConstants.editInstruction,
        input: conversation,
        tools: tools,
        config: {
          'max_output_tokens': LlmConstants.maxOutputTokens,
          'thinking_level': LlmConstants.thinkingLevel,
        },
        onUsage: onUsage,
        cancelled: cancelled,
      );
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

  Future<String> improvePrompt({
    required String apiKey,
    required String prompt,
    required void Function(TokenUsage usage) onUsage,
    Future<void>? cancelled,
  }) async {
    final arguments = await _askSmallModel(
      apiKey: apiKey,
      instruction: LlmConstants.improveInstruction,
      content: [_text(prompt)],
      tool: LlmConstants.improveTool,
      onUsage: onUsage,
      cancelled: cancelled,
    );
    final improved = arguments[LlmConstants.prompt];
    if (improved is! String || improved.trim().isEmpty) {
      throw const ApiException(ApiFailure.badResponse);
    }
    return cleanText(improved, EditRequestConstants.maxPromptLength);
  }

  Future<PickedThumbnail> pickThumbnail({
    required String apiKey,
    required List<TimedFrame> frames,
    required void Function(TokenUsage usage) onUsage,
    Future<void>? cancelled,
  }) async {
    final arguments = await _askSmallModel(
      apiKey: apiKey,
      instruction: LlmConstants.thumbnailInstruction,
      content: [
        for (final (index, frame) in frames.indexed) ...[
          _text('Frame ${index + 1}'),
          frame.toJson(),
        ],
      ],
      tool: LlmConstants.thumbnailTool,
      onUsage: onUsage,
      cancelled: cancelled,
    );
    final number = arguments[LlmConstants.frame];
    final reason = arguments[LlmConstants.reason];
    if (number is! int || number < 1 || number > frames.length) {
      throw const ApiException(ApiFailure.badResponse);
    }
    return PickedThumbnail(
      frame: frames[number - 1],
      reason: reason is String
          ? cleanText(reason, LlmConstants.maxReasonLength)
          : '',
    );
  }

  /// Asks one question and makes the model answer it by calling [tool].
  Future<Map<String, dynamic>> _askSmallModel({
    required String apiKey,
    required String instruction,
    required List<Map<String, Object>> content,
    required Map<String, Object> tool,
    required void Function(TokenUsage usage) onUsage,
    Future<void>? cancelled,
  }) async {
    final steps = await _ask(
      apiKey: apiKey,
      model: smallModel,
      instruction: instruction,
      input: [
        {'type': 'user_input', 'content': content},
      ],
      tools: [tool],
      config: {
        'max_output_tokens': LlmConstants.smallMaxOutputTokens,
        'thinking_level': LlmConstants.smallThinkingLevel,
        'tool_choice': 'any',
      },
      onUsage: onUsage,
      cancelled: cancelled,
    );
    final calls = _readToolCalls(steps);
    if (calls.isEmpty) throw const ApiException(ApiFailure.badResponse);
    return calls.first.arguments;
  }

  Future<List<Map<String, dynamic>>> _ask({
    required String apiKey,
    required String model,
    required String instruction,
    required List<Map<String, dynamic>> input,
    required List<Map<String, Object>> tools,
    required Map<String, Object> config,
    required void Function(TokenUsage usage) onUsage,
    required Future<void>? cancelled,
  }) async {
    final response = await _service.generate(
      apiKey: apiKey,
      cancelled: cancelled,
      body: {
        'model': model,
        'store': false,
        'system_instruction': instruction,
        'input': input,
        'tools': tools,
        'generation_config': config,
      },
    );
    if (response['usage'] case final Map<String, dynamic> usage) {
      onUsage(TokenUsage.fromJson(usage));
    }
    final failure = failureInAnswer(response);
    if (failure != null) throw ApiException(failure);
    return _readSteps(response);
  }

  static Map<String, Object> _text(String text) => {
    'type': 'text',
    'text': text,
  };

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

import 'dart:convert';
import 'dart:typed_data';

import '../api_exception.dart';
import 'llm_constants.dart';
import 'llm_service.dart';

typedef TimedFrame = ({Duration time, Uint8List jpeg});
typedef TrimSuggestion = ({Duration start, Duration end});

class LlmRepo {
  const LlmRepo(this._service, {required this.model});

  final LlmService _service;
  final String model;

  Future<TrimSuggestion> suggestTrim({
    required String apiKey,
    required String request,
    required Duration videoLength,
    required List<TimedFrame> frames,
  }) async {
    final response = await _service.generate(
      apiKey: apiKey,
      body: {
        'model': model,
        'store': false,
        'system_instruction': LlmConstants.trimInstruction,
        'input': [
          _text('Video length: ${_toSeconds(videoLength)}'),
          for (final frame in frames) ...[
            _text('Frame at ${_toSeconds(frame.time)}'),
            {
              'type': 'image',
              'mime_type': 'image/jpeg',
              'data': base64Encode(frame.jpeg),
            },
          ],
          _text('Request: $request'),
        ],
        'response_format': {
          'type': 'text',
          'mime_type': 'application/json',
          'schema': LlmConstants.trimAnswerSchema,
        },
      },
    );
    return _parseSuggestion(response);
  }

  TrimSuggestion _parseSuggestion(Map<String, dynamic> response) {
    final bool isFound;
    final TrimSuggestion suggestion;
    try {
      final answer = jsonDecode(_outputText(response)) as Map<String, dynamic>;
      isFound = answer['found'] as bool;
      suggestion = (
        start: _fromSeconds(answer['start_seconds'] as num),
        end: _fromSeconds(answer['end_seconds'] as num),
      );
    } on Object {
      throw const ApiException(ApiFailure.badResponse);
    }

    if (!isFound) throw const ApiException(ApiFailure.noMatch);
    if (suggestion.end <= suggestion.start) {
      throw const ApiException(ApiFailure.badResponse);
    }
    return suggestion;
  }

  String _outputText(Map<String, dynamic> response) {
    final steps = (response['steps'] as List).cast<Map<String, dynamic>>();
    final output = steps.lastWhere((step) => step['type'] == 'model_output');
    return (output['content'] as List)
        .cast<Map<String, dynamic>>()
        .where((content) => content['type'] == 'text')
        .map((content) => content['text'] as String)
        .join();
  }

  static Map<String, String> _text(String text) => {
    'type': 'text',
    'text': text,
  };

  static String _toSeconds(Duration duration) =>
      '${(duration.inMilliseconds / 1000).toStringAsFixed(2)}s';

  static Duration _fromSeconds(num seconds) =>
      Duration(milliseconds: (seconds * 1000).round());
}

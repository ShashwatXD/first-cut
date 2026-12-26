import 'dart:convert';
import 'dart:typed_data';

import 'package:first_cut/api/api_client.dart';
import 'package:first_cut/api/api_exception.dart';
import 'package:first_cut/api/llm/llm_repo.dart';
import 'package:first_cut/api/llm/llm_service.dart';
import 'package:first_cut/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _videoUri = 'https://example.com/v1beta/files/abc';

void main() {
  late List<http.Request> sentRequests;

  late TokenUsage usage;

  setUp(() {
    sentRequests = [];
    usage = const TokenUsage();
  });

  LlmRepo repoAnswering(String name, Map<String, Object> arguments) => LlmRepo(
    LlmService(
      ApiClient(
        MockClient((request) async {
          sentRequests.add(request);
          return http.Response(
            jsonEncode({
              'steps': [
                {
                  'type': 'function_call',
                  'id': 'call-1',
                  'name': name,
                  'arguments': arguments,
                },
              ],
              'usage': {'total_input_tokens': 40},
            }),
            200,
          );
        }),
      ),
    ),
    model: 'test-model',
    smallModel: 'small-model',
  );

  test('the small model improves a prompt', () async {
    final improved =
        await repoAnswering('write_request', {
          'prompt': ' Keep the jump,\nuntil the landing. ',
        }).improvePrompt(
          apiKey: 'test-key',
          prompt: 'the jump',
          onUsage: (added) => usage += added,
        );
    expect(improved, 'Keep the jump, until the landing.');
    expect(usage.total, 40);
    final body = jsonDecode(sentRequests.single.body) as Map<String, dynamic>;
    expect(body['model'], 'small-model');
    expect(body['generation_config']['tool_choice'], 'any');
  });

  test('a thumbnail must be one of the frames that were sent', () async {
    final frames = [
      for (final second in [2, 5])
        TimedFrame(
          time: Duration(seconds: second),
          jpeg: Uint8List.fromList([second]),
        ),
    ];
    Future<PickedThumbnail> pick(int frame) => repoAnswering('pick_frame', {
      'frame': frame,
      'reason': 'Sharp and bright.',
    }).pickThumbnail(apiKey: 'test-key', frames: frames, onUsage: (_) {});
    expect((await pick(2)).frame.time, const Duration(seconds: 5));
    for (final wrong in [0, 3]) {
      await expectLater(
        pick(wrong),
        throwsA(
          isA<ApiException>().having(
            (error) => error.failure,
            'failure',
            ApiFailure.badResponse,
          ),
        ),
      );
    }
  });

  Future<List<ToolCall>> requestWith(
    List<http.Response> responses, {
    List<ToolCall> Function(List<ToolCall> calls)? runTools,
  }) {
    final nextResponse = responses.iterator;
    final client = MockClient((request) async {
      sentRequests.add(request);
      nextResponse.moveNext();
      return nextResponse.current;
    });
    final service = LlmService(ApiClient(client));
    return LlmRepo(
      service,
      model: 'test-model',
      smallModel: 'small-model',
    ).requestEdit(
      apiKey: 'test-key',
      request: EditRequest(
        prompt: 'keep the smile',
        edit: VideoEdit(
          timeline:
              Timeline.full(
                    videoPath: '/video.mp4',
                    const Duration(seconds: 10),
                    minLength: const Duration(seconds: 1),
                  )
                  .withStart(const Duration(seconds: 1))
                  .withEnd(const Duration(seconds: 9)),
        ),
        videos: [const UploadedVideo(uri: _videoUri, mimeType: 'video/mov')],
      ),
      tools: [
        {'type': 'function', 'name': 'remove_part'},
      ],
      runTools: runTools ?? (calls) => calls,
      onUsage: (added) => usage += added,
    );
  }

  const thought = {'type': 'thought', 'signature': 'abc'};
  const functionCall = {
    'type': 'function_call',
    'id': 'call-1',
    'name': 'remove_part',
    'arguments': {'start_seconds': 0, 'end_seconds': 2.5},
  };

  http.Response answer(List<Object> steps) =>
      http.Response(jsonEncode({'steps': steps}), 200);

  Map<String, dynamic> bodyOf(http.Request request) =>
      jsonDecode(request.body) as Map<String, dynamic>;

  Matcher failsWith(ApiFailure failure) => throwsA(
    isA<ApiException>().having((error) => error.failure, 'failure', failure),
  );

  test('reads the tool calls from the answer', () async {
    final calls = await requestWith([
      answer([thought, functionCall]),
    ]);
    expect(calls.single.name, 'remove_part');
    expect(calls.single.arguments, functionCall['arguments']);
  });

  test('sends the tools and what is kept now', () async {
    await requestWith([
      answer([functionCall]),
    ]);
    final body = bodyOf(sentRequests.single);
    expect(body['store'], isFalse);
    expect(body['model'], 'test-model');
    expect(body['tools'], hasLength(1));
    expect(body['generation_config']['max_output_tokens'], 2048);
    expect(
      body['input'][0]['content'],
      contains(
        equals({'type': 'video', 'uri': _videoUri, 'mime_type': 'video/mov'}),
      ),
    );
    expect(
      sentRequests.single.body,
      contains('Clip 1: 0.00s to 8.00s in the cut = video 1, 1.00s to 9.00s'),
    );
  });

  test('sends the key in a header and never in the URL or body', () async {
    await requestWith([
      answer([functionCall]),
    ]);
    final request = sentRequests.single;
    expect(request.headers['x-goog-api-key'], 'test-key');
    expect(request.url.toString(), isNot(contains('test-key')));
    expect(request.body, isNot(contains('test-key')));
  });

  test('tells the model what was wrong and lets it try again', () async {
    final response = answer([thought, functionCall]);
    final calls = await requestWith(
      [response, response],
      runTools: (calls) => sentRequests.length == 1
          ? throw const ToolCallException('Too long.')
          : calls,
    );
    expect(calls, hasLength(1));

    final input = bodyOf(sentRequests.last)['input'] as List;
    expect(input.sublist(1, 3), [thought, functionCall]);
    expect(input.last['type'], 'function_result');
    expect(input.last['call_id'], 'call-1');
    expect(jsonEncode(input.last), contains('Too long.'));
  });

  test('gives up after the second wrong try', () async {
    final response = answer([functionCall]);
    await expectLater(
      requestWith([
        response,
        response,
      ], runTools: (_) => throw const ToolCallException('Too long.')),
      failsWith(ApiFailure.badResponse),
    );
    expect(sentRequests, hasLength(2));
  });

  test('reports when the model calls no tool', () {
    final response = answer([
      {'type': 'model_output', 'content': <Object>[]},
    ]);
    expect(requestWith([response]), failsWith(ApiFailure.noMatch));
  });

  test('rejects an answer that is not in the expected shape', () {
    for (final response in [
      answer([]),
      answer([
        {'type': 'function_call', 'id': 'call-1'},
      ]),
    ]) {
      expect(requestWith([response]), failsWith(ApiFailure.badResponse));
    }
  });

  test('counts the tokens, also when the answer is cut off', () async {
    final response = http.Response(
      jsonEncode({
        'status': 'incomplete',
        'steps': [functionCall],
        'usage': {
          'total_input_tokens': 300,
          'total_output_tokens': 20,
          'total_thought_tokens': 5,
        },
      }),
      200,
    );
    await expectLater(requestWith([response]), failsWith(ApiFailure.cutOff));
    expect(usage.total, 325);
  });

  test('maps the error codes of Gemini to a failure', () {
    http.Response error(int status, String code) => http.Response(
      jsonEncode({
        'error': {'code': code},
      }),
      status,
    );
    final failures = {
      error(400, 'safety'): ApiFailure.blocked,
      error(200, 'prohibited_content'): ApiFailure.blocked,
      error(429, 'rate_limit_exceeded'): ApiFailure.tooManyRequests,
      error(429, 'quota_exceeded'): ApiFailure.limitReached,
      error(500, 'malformed_function_call'): ApiFailure.badResponse,
    };
    failures.forEach((response, failure) {
      expect(requestWith([response]), failsWith(failure));
    });
  });

  test('maps each HTTP error to a failure', () {
    final failures = {
      http.Response('[{"reason": "API_KEY_INVALID"}]', 400):
          ApiFailure.unauthorized,
      http.Response('', 401): ApiFailure.unauthorized,
      http.Response('', 402): ApiFailure.limitReached,
      http.Response('', 429): ApiFailure.limitReached,
      http.Response('', 503): ApiFailure.unavailable,
    };
    failures.forEach((response, failure) {
      expect(requestWith([response]), failsWith(failure));
    });
  });
}

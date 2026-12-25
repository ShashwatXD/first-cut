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

void main() {
  late List<http.Request> sentRequests;

  setUp(() => sentRequests = []);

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
    return LlmRepo(service, model: 'test-model').requestEdit(
      apiKey: 'test-key',
      request: EditRequest(
        prompt: 'keep the smile',
        videoLength: const Duration(seconds: 10),
        keptParts: [
          TimeRange(
            start: const Duration(seconds: 1),
            end: const Duration(seconds: 9),
          ),
        ],
        frames: [
          TimedFrame(
            time: const Duration(seconds: 5),
            jpeg: Uint8List.fromList([1, 2]),
          ),
        ],
      ),
      tools: [
        {'type': 'function', 'name': 'remove_part'},
      ],
      runTools: runTools ?? (calls) => calls,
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
    expect(sentRequests.single.body, contains('Kept now: 1.00s to 9.00s'));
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

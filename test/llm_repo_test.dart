import 'dart:convert';
import 'dart:typed_data';

import 'package:first_cut/api/api_client.dart';
import 'package:first_cut/api/api_exception.dart';
import 'package:first_cut/api/llm/llm_repo.dart';
import 'package:first_cut/api/llm/llm_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late http.Request sentRequest;

  Future<TrimSuggestion> suggestWith(http.Response response) {
    final client = MockClient((request) async {
      sentRequest = request;
      return response;
    });
    final service = LlmService(ApiClient(client));
    return LlmRepo(service, model: 'test-model').suggestTrim(
      apiKey: 'test-key',
      request: 'keep the smile',
      videoLength: const Duration(seconds: 10),
      frames: [
        (time: const Duration(seconds: 5), jpeg: Uint8List.fromList([1, 2])),
      ],
    );
  }

  http.Response answer(Map<String, Object> answer) => http.Response(
    jsonEncode({
      'steps': [
        {'type': 'thought'},
        {
          'type': 'model_output',
          'content': [
            {'type': 'text', 'text': jsonEncode(answer)},
          ],
        },
      ],
    }),
    200,
  );

  Matcher failsWith(ApiFailure failure) => throwsA(
    isA<ApiException>().having((error) => error.failure, 'failure', failure),
  );

  test('reads the start and end from the answer', () async {
    final suggestion = await suggestWith(
      answer({'found': true, 'start_seconds': 2.5, 'end_seconds': 6}),
    );
    expect(suggestion.start, const Duration(milliseconds: 2500));
    expect(suggestion.end, const Duration(seconds: 6));
  });

  test('sends the key in a header and never in the URL or body', () async {
    await suggestWith(
      answer({'found': true, 'start_seconds': 1, 'end_seconds': 2}),
    );
    expect(sentRequest.headers['x-goog-api-key'], 'test-key');
    expect(sentRequest.url.toString(), isNot(contains('test-key')));
    expect(sentRequest.body, isNot(contains('test-key')));

    final body = jsonDecode(sentRequest.body) as Map<String, dynamic>;
    expect(body['store'], isFalse);
    expect(body['model'], 'test-model');
  });

  test('reports when no part matches', () {
    final response = answer({
      'found': false,
      'start_seconds': 0,
      'end_seconds': 0,
    });
    expect(suggestWith(response), failsWith(ApiFailure.noMatch));
  });

  test('rejects an answer that ends before it starts', () {
    final response = answer({
      'found': true,
      'start_seconds': 6,
      'end_seconds': 2,
    });
    expect(suggestWith(response), failsWith(ApiFailure.badResponse));
  });

  test('rejects an answer that is not in the expected shape', () {
    expect(
      suggestWith(http.Response('{"steps": []}', 200)),
      failsWith(ApiFailure.badResponse),
    );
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
      expect(suggestWith(response), failsWith(failure));
    });
  });
}

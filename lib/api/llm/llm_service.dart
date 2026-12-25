import '../api_client.dart';
import 'llm_constants.dart';
import 'llm_errors.dart';

class LlmService {
  const LlmService(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> generate({
    required String apiKey,
    required Map<String, Object?> body,
    Future<void>? cancelled,
  }) => _client.send(
    'POST',
    Uri.parse(LlmConstants.url),
    headers: {
      'x-goog-api-key': apiKey,
      'Api-Revision': LlmConstants.apiRevision,
    },
    body: body,
    timeout: LlmConstants.timeout,
    cancelled: cancelled,
    readFailure: (response) => failureInErrorBody(response.body),
  );
}

import '../api_client.dart';
import '../api_exception.dart';
import 'llm_constants.dart';

class LlmService {
  const LlmService(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> generate({
    required String apiKey,
    required Map<String, Object?> body,
  }) => _client.send(
    'POST',
    Uri.parse(LlmConstants.url),
    headers: {
      'x-goog-api-key': apiKey,
      'Api-Revision': LlmConstants.apiRevision,
    },
    body: body,
    timeout: LlmConstants.timeout,
    // Gemini answers a wrong key with 400, not 401.
    readFailure: (response) =>
        response.body.contains(LlmConstants.invalidKeyReason)
        ? ApiFailure.unauthorized
        : null,
  );
}

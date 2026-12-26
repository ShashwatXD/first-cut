import 'dart:io';

import '../api_client.dart';
import '../api_exception.dart';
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
    headers: {..._keyHeader(apiKey), 'Api-Revision': LlmConstants.apiRevision},
    body: body,
    timeout: LlmConstants.timeout,
    cancelled: cancelled,
    readFailure: (response) => failureInErrorBody(response.body),
  );

  /// Gives back where to send the bytes of the file.
  Future<Uri> startUpload({
    required String apiKey,
    required int size,
    required String mimeType,
    Future<void>? cancelled,
  }) async {
    final response = await _client.sendRaw(
      'POST',
      Uri.parse(LlmConstants.uploadUrl),
      headers: {
        ..._keyHeader(apiKey),
        'X-Goog-Upload-Protocol': 'resumable',
        'X-Goog-Upload-Command': 'start',
        'X-Goog-Upload-Header-Content-Length': '$size',
        'X-Goog-Upload-Header-Content-Type': mimeType,
      },
      body: {
        'file': {'display_name': LlmConstants.uploadName},
      },
      cancelled: cancelled,
      readFailure: (response) => failureInErrorBody(response.body),
    );
    final url = response.headers['x-goog-upload-url'];
    if (url == null) throw const ApiException(ApiFailure.badResponse);
    return Uri.parse(url);
  }

  Future<Map<String, dynamic>> uploadFile(
    Uri url,
    File file, {
    required void Function(double progress) onProgress,
    Future<void>? cancelled,
  }) => _client.send(
    'POST',
    url,
    headers: const {
      'X-Goog-Upload-Offset': '0',
      'X-Goog-Upload-Command': 'upload, finalize',
    },
    file: file,
    onProgress: onProgress,
    timeout: LlmConstants.uploadTimeout,
    cancelled: cancelled,
    readFailure: (response) => failureInErrorBody(response.body),
  );

  Future<Map<String, dynamic>> getFile({
    required String apiKey,
    required String name,
    Future<void>? cancelled,
  }) => _client.send(
    'GET',
    Uri.parse('${LlmConstants.apiUrl}/$name'),
    headers: _keyHeader(apiKey),
    cancelled: cancelled,
    readFailure: (response) => failureInErrorBody(response.body),
  );

  static Map<String, String> _keyHeader(String apiKey) => {
    'x-goog-api-key': apiKey,
  };
}

import '../api_client.dart';

class BackendService {
  const BackendService(this._client, {required this.baseUrl});

  final ApiClient _client;
  final String baseUrl;

  Future<Map<String, dynamic>> get(String path) =>
      _client.send('GET', Uri.parse('$baseUrl$path'));

  Future<Map<String, dynamic>> post(
    String path, {
    required Map<String, Object?> body,
  }) => _client.send('POST', Uri.parse('$baseUrl$path'), body: body);
}

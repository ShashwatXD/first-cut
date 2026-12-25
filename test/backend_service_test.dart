import 'package:first_cut/api/api_client.dart';
import 'package:first_cut/api/api_exception.dart';
import 'package:first_cut/api/backend/backend_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  BackendService serviceWith(MockClientHandler handler) => BackendService(
    ApiClient(MockClient(handler)),
    baseUrl: 'https://backend.test',
  );

  test('calls the backend without the Gemini key header', () async {
    late http.Request sentRequest;
    final service = serviceWith((request) async {
      sentRequest = request;
      return http.Response('{"id": 1}', 201);
    });

    expect(await service.post('/cuts', body: {'length': 5}), {'id': 1});
    expect(sentRequest.url.toString(), 'https://backend.test/cuts');
    expect(sentRequest.headers, isNot(contains('x-goog-api-key')));
  });

  test('uses the shared failures', () {
    final service = serviceWith((request) async => http.Response('', 401));
    expect(
      service.get('/cuts'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.failure,
          'failure',
          ApiFailure.unauthorized,
        ),
      ),
    );
  });
}

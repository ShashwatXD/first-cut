import 'dart:async';
import 'dart:io';

import 'package:first_cut/api/api_client.dart';
import 'package:first_cut/api/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  late HttpServer server;
  late http.Client client;
  late Uri url;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((_) {});
    url = Uri.parse('http://127.0.0.1:${server.port}');
    client = http.Client();
  });

  tearDown(() async {
    client.close();
    await server.close(force: true);
  });

  Matcher failsWith(ApiFailure failure) => throwsA(
    isA<ApiException>().having((error) => error.failure, 'failure', failure),
  );

  test('cancelling stops a request that is waiting', () async {
    final cancelled = Completer<void>();
    final answer = ApiClient(
      client,
    ).send('GET', url, cancelled: cancelled.future);
    Timer(const Duration(milliseconds: 100), cancelled.complete);
    await expectLater(answer, failsWith(ApiFailure.cancelled));
  });

  test('a slow request ends with a timeout', () async {
    final answer = ApiClient(
      client,
    ).send('GET', url, timeout: const Duration(milliseconds: 100));
    await expectLater(answer, failsWith(ApiFailure.timeout));
  });
}

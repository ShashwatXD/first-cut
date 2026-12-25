import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_constants.dart';
import 'api_exception.dart';

class ApiClient {
  const ApiClient(this._client);

  final http.Client _client;

  Future<Map<String, dynamic>> send(
    String method,
    Uri url, {
    Map<String, String> headers = const {},
    Map<String, Object?>? body,
    Duration timeout = ApiConstants.timeout,
    ApiFailure? Function(http.Response response)? readFailure,
  }) async {
    final request = http.Request(method, url)..headers.addAll(headers);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final response = await _send(request, timeout);
    final isSuccess = response.statusCode >= 200 && response.statusCode < 300;
    if (!isSuccess) {
      throw ApiException(readFailure?.call(response) ?? _failureOf(response));
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } on Object {
      throw const ApiException(ApiFailure.badResponse);
    }
  }

  Future<http.Response> _send(http.Request request, Duration timeout) async {
    try {
      return await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on TimeoutException {
      throw const ApiException(ApiFailure.timeout);
    } on http.ClientException {
      throw const ApiException(ApiFailure.offline);
    } on IOException {
      throw const ApiException(ApiFailure.offline);
    }
  }

  ApiFailure _failureOf(http.Response response) =>
      switch (response.statusCode) {
        HttpStatus.unauthorized ||
        HttpStatus.forbidden => ApiFailure.unauthorized,
        HttpStatus.paymentRequired ||
        HttpStatus.tooManyRequests => ApiFailure.limitReached,
        _ => ApiFailure.unavailable,
      };
}

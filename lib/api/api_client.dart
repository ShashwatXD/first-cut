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
    Future<void>? cancelled,
    ApiFailure? Function(http.Response response)? readFailure,
  }) async {
    final abort = Completer<void>();
    void stop() {
      if (!abort.isCompleted) abort.complete();
    }

    unawaited(cancelled?.then((_) => stop()));
    final request = http.AbortableRequest(
      method,
      url,
      abortTrigger: abort.future,
    )..headers.addAll(headers);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final response = await _send(request, timeout, onTimeout: stop);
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

  Future<http.Response> _send(
    http.Request request,
    Duration timeout, {
    required void Function() onTimeout,
  }) async {
    try {
      return await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on TimeoutException {
      onTimeout();
      throw const ApiException(ApiFailure.timeout);
    } on http.RequestAbortedException {
      throw const ApiException(ApiFailure.cancelled);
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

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
    File? file,
    void Function(double progress)? onProgress,
    Duration timeout = ApiConstants.timeout,
    Future<void>? cancelled,
    ApiFailure? Function(http.Response response)? readFailure,
  }) async {
    final response = await sendRaw(
      method,
      url,
      headers: headers,
      body: body,
      file: file,
      onProgress: onProgress,
      timeout: timeout,
      cancelled: cancelled,
      readFailure: readFailure,
    );
    try {
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } on Object {
      throw const ApiException(ApiFailure.badResponse);
    }
  }

  /// Sends [body] as JSON, or streams [file] so it never fills the memory.
  Future<http.Response> sendRaw(
    String method,
    Uri url, {
    Map<String, String> headers = const {},
    Map<String, Object?>? body,
    File? file,
    void Function(double progress)? onProgress,
    Duration timeout = ApiConstants.timeout,
    Future<void>? cancelled,
    ApiFailure? Function(http.Response response)? readFailure,
  }) async {
    final abort = Completer<void>();
    void stop() {
      if (!abort.isCompleted) abort.complete();
    }

    unawaited(cancelled?.then((_) => stop()));
    final http.BaseRequest request;
    if (file != null) {
      request = await _fileRequest(method, url, file, onProgress, abort.future);
    } else {
      final jsonRequest = http.AbortableRequest(
        method,
        url,
        abortTrigger: abort.future,
      );
      if (body != null) {
        jsonRequest.headers['Content-Type'] = 'application/json';
        jsonRequest.body = jsonEncode(body);
      }
      request = jsonRequest;
    }
    request.headers.addAll(headers);

    final response = await _send(request, timeout, onTimeout: stop);
    final isSuccess = response.statusCode >= 200 && response.statusCode < 300;
    if (!isSuccess) {
      throw ApiException(readFailure?.call(response) ?? _failureOf(response));
    }
    return response;
  }

  Future<http.BaseRequest> _fileRequest(
    String method,
    Uri url,
    File file,
    void Function(double progress)? onProgress,
    Future<void> abortTrigger,
  ) async {
    final size = await file.length();
    final request = http.AbortableStreamedRequest(
      method,
      url,
      abortTrigger: abortTrigger,
    )..contentLength = size;
    var sentBytes = 0;
    final bytes = file.openRead().map((chunk) {
      sentBytes += chunk.length;
      onProgress?.call(sentBytes / size);
      return chunk;
    });
    // A failure also ends the request itself, which reports it.
    unawaited(
      request.sink
          .addStream(bytes)
          .then((_) => request.sink.close())
          .catchError((_) {}),
    );
    return request;
  }

  Future<http.Response> _send(
    http.BaseRequest request,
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

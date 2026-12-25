import 'dart:convert';

import '../api_exception.dart';
import 'llm_constants.dart';

ApiFailure? failureInErrorBody(String body) {
  // Gemini answers a wrong key with 400, not 401.
  if (body.contains(LlmConstants.invalidKeyReason)) {
    return ApiFailure.unauthorized;
  }
  try {
    final json = jsonDecode(body);
    return json is Map<String, dynamic> ? _failureOf(json['error']) : null;
  } on FormatException {
    return null;
  }
}

ApiFailure? failureInAnswer(Map<String, dynamic> response) =>
    _failureOf(response['error']) ??
    (response['status'] == LlmConstants.incompleteStatus
        ? ApiFailure.cutOff
        : null);

ApiFailure? _failureOf(Object? error) {
  final code = error is Map ? error['code'] : null;
  if (LlmConstants.blockedCodes.contains(code)) return ApiFailure.blocked;
  if (LlmConstants.busyCodes.contains(code)) return ApiFailure.tooManyRequests;
  if (LlmConstants.brokenAnswerCodes.contains(code)) {
    return ApiFailure.badResponse;
  }
  return null;
}

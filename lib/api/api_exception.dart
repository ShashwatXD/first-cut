enum ApiFailure {
  missingKey,
  unauthorized,
  limitReached,
  offline,
  timeout,
  noMatch,
  badResponse,
  unavailable,
}

class ApiException implements Exception {
  const ApiException(this.failure);

  final ApiFailure failure;

  @override
  String toString() => 'ApiException(${failure.name})';
}

enum ApiFailure {
  missingKey,
  unauthorized,
  limitReached,
  tooManyRequests,
  budgetReached,
  offline,
  timeout,
  cancelled,
  blocked,
  cutOff,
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

import '../../api/api_exception.dart';

String promptErrorMessage(Object error) {
  final failure = error is ApiException ? error.failure : null;
  return switch (failure) {
    ApiFailure.missingKey => 'Add your Gemini key in Settings first.',
    ApiFailure.unauthorized =>
      'Gemini did not accept your key. Check Settings.',
    ApiFailure.limitReached => 'Your Gemini limit or credits are used up.',
    ApiFailure.offline => 'You are offline. Check your internet.',
    ApiFailure.timeout => 'This took too long. Try again.',
    ApiFailure.noMatch => 'Could not find that part. Describe it another way.',
    ApiFailure.badResponse ||
    ApiFailure.unavailable ||
    null => 'Something went wrong. Try again.',
  };
}

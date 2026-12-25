import '../../api/api_exception.dart';

enum PromptErrorAction { retry, openSettings }

typedef PromptError = ({String message, PromptErrorAction? action});

PromptError promptErrorOf(Object error) {
  final failure = error is ApiException ? error.failure : null;
  final message = switch (failure) {
    ApiFailure.missingKey => 'Add your Gemini key in Settings first.',
    ApiFailure.unauthorized =>
      'Gemini did not accept your key. Check Settings.',
    ApiFailure.limitReached => 'Your Gemini limit or credits are used up.',
    ApiFailure.tooManyRequests => 'Too many requests. Wait a minute.',
    ApiFailure.budgetReached =>
      'You reached the AI limit for today. You can still cut by hand.',
    ApiFailure.offline => 'You are offline. Check your internet.',
    ApiFailure.timeout => 'This took too long. Try again.',
    ApiFailure.blocked =>
      'Gemini refused this request. Describe it another way.',
    ApiFailure.cutOff => 'The answer was too long. Ask for fewer parts.',
    ApiFailure.noMatch => 'Could not find that part. Describe it another way.',
    ApiFailure.cancelled ||
    ApiFailure.badResponse ||
    ApiFailure.unavailable ||
    null => 'Something went wrong. Nothing was changed.',
  };
  final action = switch (failure) {
    ApiFailure.missingKey ||
    ApiFailure.unauthorized => PromptErrorAction.openSettings,
    ApiFailure.limitReached ||
    ApiFailure.budgetReached ||
    ApiFailure.blocked ||
    ApiFailure.cutOff ||
    ApiFailure.noMatch => null,
    _ => PromptErrorAction.retry,
  };
  return (message: message, action: action);
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_exception.dart';
import '../../design/design.dart';
import '../../providers/providers.dart';

class PromptSheet extends ConsumerStatefulWidget {
  const PromptSheet({super.key, required this.videoPath});

  final String videoPath;

  static Future<void> show(BuildContext context, {required String videoPath}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (context) => PromptSheet(videoPath: videoPath),
      );

  @override
  ConsumerState<PromptSheet> createState() => _PromptSheetState();
}

class _PromptSheetState extends ConsumerState<PromptSheet> {
  final _promptField = TextEditingController();

  @override
  void dispose() {
    _promptField.dispose();
    super.dispose();
  }

  void _submit() {
    final request = _promptField.text.trim();
    if (request.isEmpty) return;
    ref
        .read(trimSuggestionProvider(widget.videoPath).notifier)
        .suggest(request);
  }

  @override
  Widget build(BuildContext context) {
    final provider = trimSuggestionProvider(widget.videoPath);
    ref.listen(provider, (previous, next) {
      final isDone = (previous?.isLoading ?? false) && next is AsyncData;
      if (isDone) Navigator.of(context).pop();
    });
    final suggestion = ref.watch(provider);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.large,
        AppSpacing.large,
        AppSpacing.large,
        AppSpacing.large + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _promptField,
            autofocus: true,
            maxLength: 200,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: 'Which part do you want to keep?',
              hintText: 'The part where I open the box',
            ),
          ),
          if (suggestion.error case final error?) ...[
            const SizedBox(height: AppSpacing.small),
            Text(
              _messageFor(error),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
          const SizedBox(height: AppSpacing.medium),
          FilledButton(
            onPressed: suggestion.isLoading ? null : _submit,
            child: Text(suggestion.isLoading ? 'Finding it...' : 'Trim'),
          ),
        ],
      ),
    );
  }
}

String _messageFor(Object error) {
  final failure = error is ApiException ? error.failure : null;
  return switch (failure) {
    ApiFailure.missingKey => 'Add your Gemini key in Settings first.',
    ApiFailure.unauthorized => 'Gemini did not accept your key. Check Settings.',
    ApiFailure.limitReached => 'Your Gemini limit or credits are used up.',
    ApiFailure.offline => 'You are offline. Check your internet.',
    ApiFailure.timeout => 'This took too long. Try again.',
    ApiFailure.noMatch => 'Could not find that part. Describe it another way.',
    ApiFailure.badResponse ||
    ApiFailure.unavailable ||
    null => 'Something went wrong. Try again.',
  };
}

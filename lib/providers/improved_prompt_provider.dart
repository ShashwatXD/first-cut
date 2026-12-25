import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import 'ai_access.dart';
import 'api_provider.dart';
import 'tokens_used_provider.dart';

final improvedPromptProvider =
    NotifierProvider.autoDispose<ImprovedPromptController, ImprovedPrompt>(
      ImprovedPromptController.new,
    );

@immutable
class ImprovedPrompt {
  const ImprovedPrompt({
    this.original = '',
    this.improved,
    this.isWorking = false,
  });

  final String original;
  final String? improved;
  final bool isWorking;
}

class ImprovedPromptController extends Notifier<ImprovedPrompt> {
  @override
  ImprovedPrompt build() => const ImprovedPrompt();

  /// Returns null when the screen is gone or a prompt is already on its way.
  Future<String?> improve(String prompt) async {
    if (state.isWorking) return null;
    state = ImprovedPrompt(original: prompt, isWorking: true);
    final left = Completer<void>();
    ref.onDispose(left.complete);
    final tokensUsed = ref.read(tokensUsedTodayProvider.notifier);
    try {
      final apiKey = await ref.readAiKey();
      if (!ref.mounted) return null;
      ref.checkAiLimit(
        prompt.length ~/ EditRequestConstants.charactersPerToken,
      );
      final improved = await ref
          .read(llmRepoProvider)
          .improvePrompt(
            apiKey: apiKey,
            prompt: prompt,
            onUsage: (usage) => tokensUsed.add(usage.total),
            cancelled: left.future,
          );
      if (!ref.mounted) return null;
      state = ImprovedPrompt(original: prompt, improved: improved);
      return improved;
    } on Object {
      if (!ref.mounted) return null;
      state = const ImprovedPrompt();
      rethrow;
    }
  }
}

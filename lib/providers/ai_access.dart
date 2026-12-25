import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../config/app_config.dart';
import 'gemini_key_provider.dart';
import 'tokens_used_provider.dart';

/// Every AI request checks the key and the daily limit here first.
extension AiAccess on Ref {
  Future<String> readAiKey() async {
    final apiKey = await read(geminiKeyProvider.future);
    if (apiKey == null) throw const ApiException(ApiFailure.missingKey);
    return apiKey;
  }

  void checkAiLimit(int estimatedTokens) {
    final usedTokens = read(tokensUsedTodayProvider.notifier).refresh();
    if (usedTokens + estimatedTokens > AppConfig.instance.aiTokenLimit) {
      throw const ApiException(ApiFailure.budgetReached);
    }
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/secure_storage_utils.dart';

/// The user's Gemini API key, or null if none is saved.
final geminiKeyProvider = AsyncNotifierProvider<GeminiKeyController, String?>(
  GeminiKeyController.new,
);

class GeminiKeyController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() =>
      SecureStorageUtils.get(SecureStorageKeys.geminiApiKey);

  Future<void> save(String apiKey) async {
    await SecureStorageUtils.set(SecureStorageKeys.geminiApiKey, apiKey);
    state = AsyncData(apiKey);
  }

  Future<void> remove() async {
    await SecureStorageUtils.remove(SecureStorageKeys.geminiApiKey);
    state = const AsyncData(null);
  }
}

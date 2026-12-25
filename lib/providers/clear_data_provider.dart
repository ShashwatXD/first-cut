import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/preference_utils.dart';
import '../storage/secure_storage_utils.dart';
import 'chats_provider.dart';
import 'gemini_key_provider.dart';
import 'output_resolution_provider.dart';
import 'tokens_used_provider.dart';
import 'user_provider.dart';

final clearDataProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    await SecureStorageUtils.clear();
    await PreferenceUtils.clear();
    ref.invalidate(chatsProvider);
    ref.invalidate(geminiKeyProvider);
    ref.invalidate(outputResolutionProvider);
    ref.invalidate(tokensUsedTodayProvider);
    ref.invalidate(userProvider);
  },
);

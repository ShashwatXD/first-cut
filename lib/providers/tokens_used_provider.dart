import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/preference_utils.dart';

final tokensUsedTodayProvider = NotifierProvider<TokensUsedController, int>(
  TokensUsedController.new,
);

class TokensUsedController extends Notifier<int> {
  @override
  int build() => _readToday();

  void add(int tokens) {
    state = _readToday() + tokens;
    unawaited(PreferenceUtils.set(PreferenceKeys.tokensDay, _today()));
    unawaited(PreferenceUtils.set(PreferenceKeys.tokensUsed, state));
  }

  /// The app can stay open past midnight, so the saved day is checked again.
  int refresh() => state = _readToday();

  int _readToday() =>
      PreferenceUtils.get<String>(PreferenceKeys.tokensDay) == _today()
      ? PreferenceUtils.get<int>(PreferenceKeys.tokensUsed) ?? 0
      : 0;

  static String _today() => DateTime.now().toIso8601String().split('T').first;
}

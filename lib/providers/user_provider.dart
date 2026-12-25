import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/preference_utils.dart';
import 'app_user.dart';

/// The user on this phone, or null when nobody is logged in.
final userProvider = NotifierProvider<UserController, AppUser?>(
  UserController.new,
);

class UserController extends Notifier<AppUser?> {
  @override
  AppUser? build() {
    final savedUser = PreferenceUtils.get<String>(PreferenceKeys.user);
    if (savedUser == null) return null;
    return AppUser.fromJson(jsonDecode(savedUser) as Map<String, dynamic>);
  }

  /// Starts without answers, so every login shows the onboarding.
  Future<void> logIn(String name) => _save(AppUser(name: name));

  Future<void> finishOnboarding({
    required HeardFrom heardFrom,
    required UserRole role,
    required VideoKind videoKind,
  }) async {
    final user = state;
    if (user == null) return;
    await _save(
      AppUser(
        name: user.name,
        heardFrom: heardFrom,
        role: role,
        videoKind: videoKind,
      ),
    );
  }

  Future<void> logOut() async {
    await PreferenceUtils.remove(PreferenceKeys.user);
    state = null;
  }

  Future<void> _save(AppUser user) async {
    await PreferenceUtils.set(PreferenceKeys.user, jsonEncode(user.toJson()));
    state = user;
  }
}

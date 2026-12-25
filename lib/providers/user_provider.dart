import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../storage/preference_utils.dart';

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

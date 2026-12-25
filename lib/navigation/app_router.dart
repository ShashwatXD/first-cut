import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design/design.dart';
import '../features/editor/editor_screen.dart';
import '../features/login/login_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/welcome/welcome_screen.dart';
import '../providers/providers.dart';
import 'app_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    redirect: (context, state) =>
        _redirectFor(ref.read(userProvider), state.matchedLocation),
    routes: [
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) =>
            _fadePage(context, state, const LoginScreen()),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        pageBuilder: (context, state) =>
            _fadePage(context, state, const OnboardingScreen()),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        pageBuilder: (context, state) =>
            _fadePage(context, state, const WelcomeScreen()),
      ),
      GoRoute(
        path: AppRoutes.editor,
        redirect: (context, state) =>
            _videoPathOf(state) == null ? AppRoutes.welcome : null,
        // Fades, so the footage card can grow into the preview. It also has no
        // back swipe, which would fight with the start handle.
        pageBuilder: (context, state) => _fadePage(
          context,
          state,
          EditorScreen(
            videoPath: _videoPathOf(state)!,
            prompt: state.uri.queryParameters[AppRoutes.promptParameter] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        // Rises over the page and closes with a cross.
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const SettingsScreen(),
        ),
      ),
    ],
  );
  ref.listen(userProvider, (_, _) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});

/// Login and onboarding come first, and cannot be opened again after them.
String? _redirectFor(AppUser? user, String location) {
  final entry = switch (user) {
    null => AppRoutes.login,
    AppUser(isOnboarded: false) => AppRoutes.onboarding,
    _ => null,
  };
  if (entry != null) return location == entry ? null : entry;
  final isEntry =
      location == AppRoutes.login || location == AppRoutes.onboarding;
  return isEntry ? AppRoutes.welcome : null;
}

Page<void> _fadePage(BuildContext context, GoRouterState state, Widget child) =>
    CustomTransitionPage(
      key: state.pageKey,
      transitionDuration: AppMotion.of(context, AppMotion.cut),
      reverseTransitionDuration: AppMotion.of(context, AppMotion.standard),
      transitionsBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      child: child,
    );

String? _videoPathOf(GoRouterState state) =>
    state.uri.queryParameters[AppRoutes.videoPathParameter];

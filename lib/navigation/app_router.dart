import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/editor/editor_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/welcome/welcome_screen.dart';
import 'app_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.editor,
        redirect: (context, state) =>
            _videoPathOf(state) == null ? AppRoutes.welcome : null,
        builder: (context, state) =>
            EditorScreen(videoPath: _videoPathOf(state)!),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

String? _videoPathOf(GoRouterState state) =>
    state.uri.queryParameters[AppRoutes.videoPathParameter];

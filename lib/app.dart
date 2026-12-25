import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/app_config.dart';
import 'design/design.dart';
import 'navigation/app_router.dart';

class FirstCutApp extends ConsumerWidget {
  const FirstCutApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'First Cut',
      theme: AppTheme.dark,
      debugShowCheckedModeBanner: AppConfig.instance.showDebugBanner,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}

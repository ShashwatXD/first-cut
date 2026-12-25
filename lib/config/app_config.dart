class AppConfig {
  const AppConfig._();

  static const AppConfig instance = AppConfig._();

  String get environment =>
      const String.fromEnvironment('APP_ENV', defaultValue: 'prod');

  bool get showDebugBanner => const bool.fromEnvironment('SHOW_DEBUG_BANNER');

  Duration get maxVideoLength => const Duration(
    seconds: int.fromEnvironment('MAX_VIDEO_SECONDS', defaultValue: 300),
  );

  Duration get minTrimLength => const Duration(
    milliseconds: int.fromEnvironment('MIN_TRIM_MS', defaultValue: 1000),
  );
  String get geminiModel => const String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.5-flash',
  );

  String get backendUrl => const String.fromEnvironment('BACKEND_URL');

  int get timelineFrameCount =>
      const int.fromEnvironment('TIMELINE_FRAME_COUNT', defaultValue: 10);
}

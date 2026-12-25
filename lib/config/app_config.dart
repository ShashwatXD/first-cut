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

  /// For short jobs that need no strong model, like improving a prompt.
  String get geminiSmallModel => const String.fromEnvironment(
    'GEMINI_SMALL_MODEL',
    defaultValue: 'gemini-3.1-flash-lite',
  );

  int get aiTokenLimit =>
      const int.fromEnvironment('AI_TOKEN_LIMIT', defaultValue: 200000);

  String get backendUrl => const String.fromEnvironment('BACKEND_URL');

  int get timelineFrameCount =>
      const int.fromEnvironment('TIMELINE_FRAME_COUNT', defaultValue: 10);
}

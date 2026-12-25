abstract final class AppRoutes {
  static const login = '/login';
  static const onboarding = '/onboarding';
  static const welcome = '/';
  static const editor = '/editor';
  static const settings = '/settings';

  static const videoPathParameter = 'video';
  static const promptParameter = 'prompt';

  static String editorFor(String videoPath, {String prompt = ''}) => Uri(
    path: editor,
    queryParameters: {
      videoPathParameter: videoPath,
      if (prompt.isNotEmpty) promptParameter: prompt,
    },
  ).toString();
}

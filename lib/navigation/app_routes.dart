abstract final class AppRoutes {
  static const welcome = '/';
  static const editor = '/editor';
  static const settings = '/settings';

  static const videoPathParameter = 'video';

  static String editorFor(String videoPath) => Uri(
    path: editor,
    queryParameters: {videoPathParameter: videoPath},
  ).toString();
}

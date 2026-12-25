abstract final class LlmConstants {
  static const url =
      'https://generativelanguage.googleapis.com/v1beta/interactions';
  static const apiRevision = '2026-05-20';
  static const timeout = Duration(seconds: 45);
  static const invalidKeyReason = 'API_KEY_INVALID';
  static const maxAttempts = 2;
  static const toolCallStep = 'function_call';

  static const editInstruction =
      'You edit a video by calling tools. You get frames in order, each with '
      'its time in seconds, the parts that are kept now, and a request. All '
      'times count from the start of the original video, also after a cut. '
      'The frames are far apart, so start a little before the first frame '
      'that fits and end a little after the last one. If no frame fits, or '
      'the request is not about cutting this video, do not call a tool.';
}

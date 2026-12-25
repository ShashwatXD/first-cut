abstract final class LlmConstants {
  static const url =
      'https://generativelanguage.googleapis.com/v1beta/interactions';
  static const apiRevision = '2026-05-20';
  static const timeout = Duration(seconds: 45);
  static const invalidKeyReason = 'API_KEY_INVALID';

  static const trimInstruction =
      'You help a user trim a video. You get frames in order, each with its '
      'time in seconds, and a request that says which part to keep. '
      'Return the start and end, in seconds, of the one continuous part that '
      'fits best. Set found to false if no frame fits the request.';

  static const trimAnswerSchema = {
    'type': 'object',
    'properties': {
      'found': {'type': 'boolean'},
      'start_seconds': {'type': 'number'},
      'end_seconds': {'type': 'number'},
    },
    'required': ['found', 'start_seconds', 'end_seconds'],
  };
}

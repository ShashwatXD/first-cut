import '../models/time_range_constants.dart';

abstract final class EditorToolConstants {
  static const keepParts = 'keep_parts';
  static const keepPartsDescription =
      'Keeps only the given parts of the video and removes everything else. '
      'It replaces what is kept now. Call it once, with every part to keep.';

  static const removePart = 'remove_part';
  static const removePartDescription =
      'Removes one part of the video and closes the gap. Call it once for '
      'each part to remove.';

  static const parts = 'parts';

  static const timeRangeSchema = {
    'type': 'object',
    'properties': {
      TimeRangeConstants.startSeconds: {'type': 'number'},
      TimeRangeConstants.endSeconds: {'type': 'number'},
    },
    'required': [
      TimeRangeConstants.startSeconds,
      TimeRangeConstants.endSeconds,
    ],
  };
  static const timeRangesSchema = {
    'type': 'object',
    'properties': {
      parts: {'type': 'array', 'items': timeRangeSchema},
    },
    'required': [parts],
  };
}

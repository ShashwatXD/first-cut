import '../models/models.dart';
import 'editor_tool.dart';
import 'editor_tool_constants.dart';

final List<EditorTool> editorTools = [
  EditorTool(
    name: EditorToolConstants.keepParts,
    description: EditorToolConstants.keepPartsDescription,
    parameters: EditorToolConstants.timeRangesSchema,
    run: (edit, arguments) {
      final parts = arguments[EditorToolConstants.parts] as List;
      if (parts.length > EditorToolConstants.maxParts) {
        throw const InvalidEditException('There are too many parts.');
      }
      final timeline = edit.timeline.keepParts([
        for (final part in parts)
          _readPart(edit.timeline, part as Map<String, dynamic>),
      ]);
      return edit.copyWith(timeline: timeline);
    },
  ),
  EditorTool(
    name: EditorToolConstants.removePart,
    description: EditorToolConstants.removePartDescription,
    parameters: EditorToolConstants.timeRangeSchema,
    run: (edit, arguments) => edit.copyWith(
      timeline: edit.timeline.removePart(_readPart(edit.timeline, arguments)),
    ),
  ),
];

TimeRange _readPart(Timeline timeline, Map<String, dynamic> json) {
  final number = json[EditorToolConstants.video] as num?;
  if (number == null && timeline.videos.length > 1) {
    throw const InvalidEditException('Say which video each part is from.');
  }
  return timeline.partOfVideo(number?.toInt() ?? 1, TimeRange.fromJson(json));
}

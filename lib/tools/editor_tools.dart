import '../models/models.dart';
import 'editor_tool.dart';
import 'editor_tool_constants.dart';

final List<EditorTool> editorTools = [
  EditorTool(
    name: EditorToolConstants.keepParts,
    description: EditorToolConstants.keepPartsDescription,
    parameters: EditorToolConstants.timeRangesSchema,
    run: (timeline, arguments) => timeline.keepParts([
      for (final part in arguments[EditorToolConstants.parts] as List)
        TimeRange.fromJson(part as Map<String, dynamic>),
    ]),
  ),
  EditorTool(
    name: EditorToolConstants.removePart,
    description: EditorToolConstants.removePartDescription,
    parameters: EditorToolConstants.timeRangeSchema,
    run: (timeline, arguments) =>
        timeline.removePart(TimeRange.fromJson(arguments)),
  ),
];

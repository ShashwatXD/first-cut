import 'package:first_cut/models/models.dart';
import 'package:first_cut/tools/editor_tools.dart';
import 'package:first_cut/tools/tool_handler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const second = Duration(seconds: 1);
  final full = Timeline.full(second * 10, minLength: second);
  final handler = ToolHandler(editorTools);

  ToolCall removePart(num start, num end) => ToolCall(
    id: 'call-1',
    name: 'remove_part',
    arguments: {'start_seconds': start, 'end_seconds': end},
  );

  test('a tool gives the same result as the function it calls', () {
    final edited = handler.run(full, [
      const ToolCall(
        id: 'call-1',
        name: 'keep_parts',
        arguments: {
          'parts': [
            {'start_seconds': 1, 'end_seconds': 3.5},
            {'start_seconds': 6, 'end_seconds': 8},
          ],
        },
      ),
    ]);
    expect(
      edited,
      full.keepParts([
        TimeRange(start: second, end: second * 3.5),
        TimeRange(start: second * 6, end: second * 8),
      ]),
    );
  });

  test('runs several calls in order', () {
    final edited = handler.run(full, [removePart(0, 2), removePart(8, 10)]);
    expect(edited.parts, [TimeRange(start: second * 2, end: second * 8)]);
  });

  test('explains a call that cannot be done', () {
    final badCalls = [
      const ToolCall(id: 'call-1', name: 'add_music', arguments: {}),
      const ToolCall(id: 'call-1', name: 'keep_parts', arguments: {}),
      removePart(0, 10),
    ];
    for (final call in badCalls) {
      expect(
        () => handler.run(full, [removePart(0, 2), call]),
        throwsA(isA<ToolCallException>()),
        reason: call.name,
      );
    }
  });
}

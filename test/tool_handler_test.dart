import 'package:first_cut/models/models.dart';
import 'package:first_cut/tools/editor_tools.dart';
import 'package:first_cut/tools/tool_handler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const second = Duration(seconds: 1);
  final timeline = Timeline.full(
    videoPath: '/video.mp4',
    second * 10,
    minLength: second,
  );
  final full = VideoEdit(timeline: timeline);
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
      full.copyWith(
        timeline: timeline.keepParts([
          TimeRange(start: second, end: second * 3.5),
          TimeRange(start: second * 6, end: second * 8),
        ]),
      ),
    );
  });

  test('the AI can change the order, the effect and the transition', () {
    ToolCall keepParts(String effect) => ToolCall(
      id: 'call-1',
      name: 'keep_parts',
      arguments: {
        'parts': [
          {'start_seconds': 6, 'end_seconds': 8},
          {
            'start_seconds': 1,
            'end_seconds': 3,
            'effect': effect,
            'transition': 'fade_black',
          },
        ],
      },
    );
    final edited = handler.run(full, [keepParts('warm')]).timeline.parts;
    expect(edited.first.start, second * 6);
    expect(edited.last.effect, PartEffect.warm);
    expect(edited.last.transition, PartTransition.fadeBlack);
    expect(
      () => handler.run(full, [keepParts('sparkles')]),
      throwsA(isA<ToolCallException>()),
    );
  });

  test('runs several calls in order', () {
    final edited = handler.run(full, [removePart(0, 2), removePart(8, 10)]);
    expect(edited.timeline.parts, [
      TimeRange(start: second * 2, end: second * 8),
    ]);
  });

  test('stops an answer that asks for too much', () {
    final manyParts = ToolCall(
      id: 'call-1',
      name: 'keep_parts',
      arguments: {
        'parts': List.filled(51, {'start_seconds': 1, 'end_seconds': 2}),
      },
    );
    for (final calls in [
      List.filled(21, removePart(0, 1)),
      [manyParts],
      [removePart(0, 1e300)],
    ]) {
      expect(() => handler.run(full, calls), throwsA(isA<ToolCallException>()));
    }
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

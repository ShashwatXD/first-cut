import 'package:first_cut/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('finds a moment of the cut in the original video', () {
    const second = Duration(seconds: 1);
    final cut = Timeline.full(second * 10, minLength: second).keepParts([
      TimeRange(start: second * 2, end: second * 4),
      TimeRange(start: second * 6, end: second * 9),
    ]);
    expect(cut.positionOf(second), second * 3);
    expect(cut.positionOf(second * 2), second * 6);
    expect(cut.positionOf(second * 5), second * 9);
  });

  const second = Duration(seconds: 1);
  final full = Timeline.full(second * 10, minLength: second);

  TimeRange part(num start, num end) =>
      TimeRange(start: second * start, end: second * end);
  final throwsInvalidEdit = throwsA(isA<InvalidEditException>());

  test('starts with the whole video', () {
    expect(full.parts, [part(0, 10)]);
    expect(full.length, second * 10);
  });

  test('keeps several parts, sorted and without overlaps', () {
    final kept = full.keepParts([part(7, 9), part(1, 3), part(2, 4)]);
    expect(kept.parts, [part(1, 4), part(7, 9)]);
    expect(kept.length, second * 5);
  });

  test('keeping again replaces the old parts', () {
    final kept = full.keepParts([part(6, 8)]).keepParts([part(2, 20)]);
    expect(kept.parts, [part(2, 10)]);
  });

  test('a part that is too short grows, also at the end of the video', () {
    expect(full.keepParts([part(2, 2.2)]).parts, [part(2, 3)]);
    expect(full.keepParts([part(9.5, 10)]).parts, [part(9, 10)]);
  });

  test('removes the middle and keeps both sides', () {
    expect(full.removePart(part(4, 6)).parts, [part(0, 4), part(6, 10)]);
  });

  test('drops what is too short to keep after removing', () {
    expect(full.removePart(part(0.5, 6)).parts, [part(6, 10)]);
  });

  test('rejects edits that cannot be done', () {
    expect(() => full.keepParts([]), throwsInvalidEdit);
    expect(() => full.keepParts([part(3, 3)]), throwsInvalidEdit);
    expect(() => full.keepParts([part(10, 12)]), throwsInvalidEdit);
    expect(() => full.removePart(part(0, 10)), throwsInvalidEdit);
    expect(() => full.removePart(part(5, 4)), throwsInvalidEdit);
  });

  test('moves an edge and stays inside the limits', () {
    expect(full.withStart(second * 2).withEnd(second * 7).parts, [part(2, 7)]);
    expect(full.withStart(-second).start, Duration.zero);
    expect(full.withEnd(second * 20).end, second * 10);
    expect(full.withStart(second * 20).start, second * 9);
  });

  test('moving an edge leaves the other parts alone', () {
    final kept = full.keepParts([part(1, 3), part(6, 8)]);
    expect(kept.withStart(second * 2).parts, [part(2, 3), part(6, 8)]);
    expect(kept.withEnd(second * 9).parts, [part(1, 3), part(6, 9)]);
  });

  test('a video shorter than the minimum cannot be cut', () {
    final short = Timeline.full(second ~/ 2, minLength: second);
    expect(short.withStart(second), short);
    expect(short.withEnd(Duration.zero), short);
  });

  test('playback jumps over removed parts and starts again at the end', () {
    final kept = full.keepParts([part(1, 3), part(6, 8)]);
    Duration? jump(num seconds) =>
        kept.jumpFrom(second * seconds, tolerance: second * 0.3);
    expect(jump(0), second);
    expect(jump(2), isNull);
    expect(jump(3), second * 6);
    expect(jump(5.8), isNull);
    expect(jump(8), second);
  });
}

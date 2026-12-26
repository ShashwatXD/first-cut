import 'package:first_cut/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('finds a moment of the cut in the original video', () {
    const second = Duration(seconds: 1);
    final cut =
        Timeline.full(
          videoPath: '/video.mp4',
          second * 10,
          minLength: second,
        ).keepParts([
          TimeRange(start: second * 2, end: second * 4),
          TimeRange(start: second * 6, end: second * 9),
        ]);
    expect(cut.positionOf(second), second * 3);
    expect(cut.positionOf(second * 2), second * 6);
    expect(cut.positionOf(second * 5), second * 9);
  });

  const second = Duration(seconds: 1);
  final full = Timeline.full(
    videoPath: '/video.mp4',
    second * 10,
    minLength: second,
  );

  TimeRange part(num start, num end) =>
      TimeRange(start: second * start, end: second * end);
  final throwsInvalidEdit = throwsA(isA<InvalidEditException>());

  test('starts with the whole video', () {
    expect(full.parts, [part(0, 10)]);
    expect(full.length, second * 10);
  });

  test('keeps the parts in the given order, without overlaps', () {
    final kept = full.keepParts([part(7, 9), part(1, 3), part(2, 4)]);
    expect(kept.parts, [part(7, 9), part(1, 4)]);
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
    final short = Timeline.full(
      videoPath: '/video.mp4',
      second ~/ 2,
      minLength: second,
    );
    expect(short.withStart(second), short);
    expect(short.withEnd(Duration.zero), short);
  });

  test('an edge stops at the next kept moment, in any order', () {
    final swapped = full.keepParts([part(6, 8), part(1, 3)]);
    expect(swapped.withStart(Duration.zero).parts.first, part(3, 8));
    expect(swapped.withEnd(second * 9).parts.last, part(1, 6));
  });

  test('a split makes two clips that play as before', () {
    final split = full.splitAt(second * 4);
    expect(split.parts, [part(0, 4), part(4, 10)]);
    expect(split.length, full.length);
    expect(split.canSplitAt(second * 4.5), isFalse);
    expect(() => split.splitAt(second * 4.5), throwsInvalidEdit);
    expect(split.removePart(split.parts.first).parts, [part(4, 10)]);
  });

  test('a moved clip plays in its new place', () {
    final moved = full.splitAt(second * 4).movePart(1, 0);
    expect(moved.parts, [part(4, 10), part(0, 4)]);
    expect(moved.positionOf(second * 7), second);
    expect(moved.keptTimeOf(second), second * 7);
    expect(moved.splitAt(second * 2).parts, [
      part(4, 6),
      part(6, 10),
      part(0, 4),
    ]);
  });

  test('knows when a moment was removed', () {
    final kept = full.keepParts([part(1, 3), part(6, 8)]);
    expect(kept.keptTimeOf(second * 7), second * 3);
    expect(kept.keptTimeOf(second * 4), isNull);
  });

  test('a transition covers both sides of a cut, but not the ends', () {
    final split = full.splitAt(second * 4);
    final faded = split.replacePart(
      1,
      split.parts[1].copyWith(transition: PartTransition.fadeBlack),
    );
    double coverAt(num seconds) => faded.coverAt(second * seconds).amount;
    expect(coverAt(4), 1);
    expect(coverAt(3.85), closeTo(0.5, 0.01));
    expect(coverAt(4.15), closeTo(0.5, 0.01));
    expect(coverAt(2), 0);
    expect(coverAt(0), 0);
    expect(coverAt(10), 0);
  });

  test('an effect stays on both halves, a transition on the first one', () {
    final painted = full.replacePart(
      0,
      full.parts.first.copyWith(
        effect: PartEffect.warm,
        transition: PartTransition.fadeBlack,
      ),
    );
    final halves = painted.splitAt(second * 5).parts;
    expect(halves.map((half) => half.effect), everyElement(PartEffect.warm));
    expect(halves.last.transition, PartTransition.none);
  });

  test('a part survives saving, and old saves still open', () {
    final saved = part(
      1,
      2,
    ).copyWith(effect: PartEffect.cool, transition: PartTransition.flashWhite);
    expect(TimeRange.fromJson(saved.toJson()), saved);
    expect(
      TimeRange.fromJson(const {'start_seconds': 1, 'end_seconds': 2}),
      part(1, 2),
    );
  });
}

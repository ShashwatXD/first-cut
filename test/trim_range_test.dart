import 'package:first_cut/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const second = Duration(seconds: 1);
  final full = TrimRange.full(second * 10, minLength: second);

  test('starts with the whole video', () {
    expect(full.start, Duration.zero);
    expect(full.end, second * 10);
    expect(full.length, second * 10);
  });

  test('moves each edge without changing the other', () {
    final trimmed = full.withStart(second * 2).withEnd(second * 7);
    expect(trimmed.start, second * 2);
    expect(trimmed.end, second * 7);
  });

  test('stays inside the video', () {
    expect(full.withStart(-second).start, Duration.zero);
    expect(full.withEnd(second * 20).end, second * 10);
  });

  test('never gets shorter than the minimum length', () {
    expect(full.withStart(second * 20).start, second * 9);
    expect(full.withStart(second * 4).withEnd(second).end, second * 5);
  });

  test('a video shorter than the minimum cannot be trimmed', () {
    final short = TrimRange.full(second ~/ 2, minLength: second);
    expect(short.withStart(second).start, Duration.zero);
    expect(short.withEnd(Duration.zero).end, second ~/ 2);
  });

  test('a suggested range replaces the old one and stays inside the video', () {
    final trimmed = full.withStart(second * 6);
    final suggested = trimmed.withRange(second * 2, second * 20);
    expect(suggested.start, second * 2);
    expect(suggested.end, second * 10);
  });
}

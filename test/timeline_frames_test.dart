import 'package:first_cut/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('frame times are spread evenly inside the video', () {
    expect(frameTimes(const Duration(seconds: 10), 5), const [
      Duration(seconds: 1),
      Duration(seconds: 3),
      Duration(seconds: 5),
      Duration(seconds: 7),
      Duration(seconds: 9),
    ]);
  });
}

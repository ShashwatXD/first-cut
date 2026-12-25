import 'package:first_cut/storage/preference_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const key = 'key';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferenceUtils.init();
  });

  test('returns null for a key that was never set', () {
    expect(PreferenceUtils.get<bool>(key), isNull);
  });

  test('sets and gets every supported type', () async {
    for (final value in <Object>[true, 7, 1.5, 'text']) {
      await PreferenceUtils.set(key, value);
      expect(PreferenceUtils.get<Object>(key), value);
    }
  });

  test('removes a value', () async {
    await PreferenceUtils.set(key, true);
    await PreferenceUtils.remove(key);
    expect(PreferenceUtils.get<bool>(key), isNull);
  });

  test('rejects an unsupported type', () {
    expect(() => PreferenceUtils.set(key, DateTime(2026)), throwsArgumentError);
  });
}

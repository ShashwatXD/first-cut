import 'package:shared_preferences/shared_preferences.dart';

export 'storage_constants.dart' show PreferenceKeys;

abstract final class PreferenceUtils {
  static late SharedPreferences _preferences;

  static Future<void> init() async =>
      _preferences = await SharedPreferences.getInstance();

  static T? get<T extends Object>(String key) => _preferences.get(key) as T?;

  static Future<bool> set(String key, Object value) => switch (value) {
    final bool value => _preferences.setBool(key, value),
    final int value => _preferences.setInt(key, value),
    final double value => _preferences.setDouble(key, value),
    final String value => _preferences.setString(key, value),
    _ => throw ArgumentError.value(value, 'value', 'Unsupported type'),
  };

  static Future<bool> remove(String key) => _preferences.remove(key);

  static Future<bool> clear() => _preferences.clear();
}

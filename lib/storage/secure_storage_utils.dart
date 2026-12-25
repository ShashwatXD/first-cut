import 'package:flutter_secure_storage/flutter_secure_storage.dart';

export 'storage_constants.dart' show SecureStorageKeys;

/// For secrets only. Use `PreferenceUtils` for everything else.
abstract final class SecureStorageUtils {
  static const _storage = FlutterSecureStorage();

  static Future<String?> get(String key) => _storage.read(key: key);

  static Future<void> set(String key, String value) =>
      _storage.write(key: key, value: value);

  static Future<void> remove(String key) => _storage.delete(key: key);

  static Future<void> clear() => _storage.deleteAll();
}

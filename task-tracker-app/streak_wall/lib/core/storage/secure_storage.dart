import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Key used to store/retrieve the JWT in the device's secure enclave.
const _kTokenKey = 'streak_wall_auth_token';

const _storage = FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
  iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
);

class SecureStorageService {
  SecureStorageService._();

  static Future<String?> getToken() => _storage.read(key: _kTokenKey);

  static Future<void> saveToken(String token) =>
      _storage.write(key: _kTokenKey, value: token);

  static Future<void> deleteToken() => _storage.delete(key: _kTokenKey);
}

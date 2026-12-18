import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../utils/logger.dart';

/// Lưu dữ liệu nhạy cảm (OIDC access/refresh/id token) vào Keychain (iOS) /
/// EncryptedSharedPreferences (Android).
class SecureStorage {
  SecureStorage([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  final FlutterSecureStorage _storage;

  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (e, s) {
      AppLogger.e(
        'Đọc secure storage lỗi',
        tag: 'Secure',
        error: e,
        stackTrace: s,
      );
      return null;
    }
  }

  Future<void> write(String key, String? value) async {
    try {
      if (value == null) {
        await _storage.delete(key: key);
      } else {
        await _storage.write(key: key, value: value);
      }
    } catch (e, s) {
      AppLogger.e(
        'Ghi secure storage lỗi',
        tag: 'Secure',
        error: e,
        stackTrace: s,
      );
    }
  }

  Future<void> delete(String key) => write(key, null);

  Future<void> deleteAll() async {
    try {
      await _storage.deleteAll();
    } catch (e, s) {
      AppLogger.e(
        'Xoá secure storage lỗi',
        tag: 'Secure',
        error: e,
        stackTrace: s,
      );
    }
  }
}

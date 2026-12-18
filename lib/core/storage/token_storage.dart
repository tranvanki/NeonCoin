import 'dart:convert';

import '../../data/model/auth/auth_token.dart';
import '../config/app_constants.dart';
import 'secure_storage.dart';

/// Nguồn sự thật duy nhất về OIDC token. Giữ bản sao trong bộ nhớ để
/// [AuthInterceptor] đọc nhanh mà không chạm Keychain mỗi request.
class TokenStorage {
  TokenStorage(this._secure);

  final SecureStorage _secure;
  AuthToken? _cached;
  bool _loaded = false;

  AuthToken? get cached => _cached;

  Future<AuthToken?> load() async {
    if (_loaded) return _cached;
    final raw = await _secure.read(AppConstants.kAccessToken);
    _loaded = true;
    if (raw == null || raw.isEmpty) return null;
    try {
      _cached = AuthToken.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      await clear();
    }
    return _cached;
  }

  Future<void> save(AuthToken token) async {
    _cached = token;
    _loaded = true;
    await _secure.write(AppConstants.kAccessToken, jsonEncode(token.toJson()));
  }

  Future<void> clear() async {
    _cached = null;
    _loaded = true;
    await _secure.delete(AppConstants.kAccessToken);
    await _secure.delete(AppConstants.kUserProfile);
  }

  Future<String?> currentAccessToken() async {
    final token = _cached ?? await load();
    final value = token?.accessToken;
    return (value == null || value.isEmpty) ? null : value;
  }

  Future<String?> currentRefreshToken() async {
    final token = _cached ?? await load();
    final value = token?.refreshToken;
    return (value == null || value.isEmpty) ? null : value;
  }

  bool get hasValidSession => _cached?.isValid ?? false;
}

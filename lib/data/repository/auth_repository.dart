import '../../core/error/error_mapper.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/result/result.dart';
import '../../core/storage/token_storage.dart';
import '../../services/oidc_auth_service.dart';
import '../model/auth/user_profile.dart';

/// Điều phối phiên OIDC giữa Keycloak (`OidcAuthService`), `TokenStorage`
/// và NeonCoin Server (`GET /api/v1/me`).
class AuthRepository {
  const AuthRepository({
    required OidcAuthService oidc,
    required TokenStorage tokenStorage,
    required ApiClient api,
  })  : _oidc = oidc,
        _tokens = tokenStorage,
        _api = api;

  final OidcAuthService _oidc;
  final TokenStorage _tokens;
  final ApiClient _api;

  /// Mở trình duyệt đăng nhập PKCE, lưu token vào `flutter_secure_storage`,
  /// rồi xác thực ngay với `GET /api/v1/me` trên NeonCoin Server.
  Future<Result<UserProfile>> signIn() async {
    try {
      final token = await _oidc.signIn();
      await _tokens.save(token);

      final meResult = await getMe();
      if (meResult.isErr) {
        final err = meResult.failureOrNull!;
        if (err.isUnauthorized) {
          await _tokens.clear();
          return Err(err);
        }
        //Truong hopp BFF tam tat nhung token Keycloak hop le : dung tam tu
        //id_token
        final fallback = _oidc.profileFromIdToken(token.idToken);
        if (fallback != null) return Ok(fallback);
        return Err(err);
      }
      return meResult;
    } catch (e, s) {
      return Err(ErrorMapper.map(e, s));
    }
  }

  /// Lấy hồ sơ người dùng từ `GET /api/v1/me` (server tự trích `(iss, sub)` từ JWT).
  Future<Result<UserProfile>> getMe({ApiCancelToken? cancelToken}) =>
      _api.get<UserProfile>(
        ApiEndpoints.bffMe,
        cancelToken: cancelToken,
        parser: Parsers.objectOf(UserProfile.fromJson),
      );

  /// Khôi phục danh tính tối thiểu từ `id_token` khi BFF offline lúc khởi động.
  UserProfile? cachedProfileFromIdToken() {
    final idToken = _tokens.cached?.idToken ?? '';
    return _oidc.profileFromIdToken(idToken);
  }

  /// Làm mới access token khi `AuthInterceptor` bắt gặp 401.
  Future<bool> refreshSession() async {
    final refreshToken = await _tokens.currentRefreshToken();
    if (refreshToken == null) return false;

    final rotated = await _oidc.refresh(refreshToken);
    if (rotated == null || !rotated.isValid) return false;

    await _tokens.save(rotated);
    return true;
  }

  /// Kết thúc phiên trên Keycloak (best-effort) và xoá sạch token trong SecureStorage.
  Future<Result<Unit>> signOut() async {
    final idToken = _tokens.cached?.idToken;
    await _oidc.signOut(
      idToken: (idToken == null || idToken.isEmpty) ? null : idToken,
    );
    await _tokens.clear();
    return const Ok(unit);
  }
}

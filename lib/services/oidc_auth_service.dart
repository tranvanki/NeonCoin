import 'package:flutter_appauth/flutter_appauth.dart';

import '../core/config/app_config.dart';
import '../core/error/failure.dart';
import '../core/utils/jwt.dart';
import '../core/utils/logger.dart';
import '../data/model/auth/auth_token.dart';
import '../data/model/auth/user_profile.dart';

/// Client OIDC thực hiện Authorization Code + PKCE với Keycloak Local
/// (`realm: neoncoin-local`, public client `neoncoin-mobile`).
///
/// Toàn bộ quá trình nhập mật khẩu diễn ra trên trình duyệt hệ thống
/// (Custom Tabs / ASWebAuthenticationSession) theo chuẩn RFC 8252;
/// ứng dụng hoàn toàn không lưu client secret hay mật khẩu người dùng.
class OidcAuthService {
  OidcAuthService({
    required AppConfig config,
    FlutterAppAuth? appAuth,
  })  : _config = config,
        _appAuth = appAuth ?? const FlutterAppAuth();

  final AppConfig _config;
  final FlutterAppAuth _appAuth;

  static const List<String> _scopes = [
    'openid',
    'profile',
    'email',
    'offline_access',
  ];

  String get _discoveryUrl =>
      '${_config.oidcIssuer}/.well-known/openid-configuration';

  Future<AuthToken> signIn() async {
    AppLogger.i(
      'Đăng nhập Keycloak OIDC — issuer=${_config.oidcIssuer} '
      'client_id=${_config.oidcClientId} '
      'redirect_uri=${_config.oidcRedirectUri}',
      tag: 'Oidc',
    );

    try {
      final result = await _appAuth.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          _config.oidcClientId,
          _config.oidcRedirectUri,
          discoveryUrl: _discoveryUrl,
          scopes: _scopes,
          // Cho phép HTTP khi chạy Keycloak local ở môi trường dev.
          allowInsecureConnections: !_config.isProd,
        ),
      );
      return _toToken(result);
    } on FlutterAppAuthUserCancelledException {
      throw const Failure(
        kind: FailureKind.cancelled,
        message: 'Bạn đã huỷ đăng nhập.',
      );
    } on FlutterAppAuthPlatformException catch (e, s) {
      throw _mapPlatformError(e, s);
    } catch (e, s) {
      AppLogger.e('Đăng nhập OIDC lỗi', tag: 'Oidc', error: e, stackTrace: s);
      throw Failure.unknown(
        'Không kết nối được Keycloak Local. Hãy kiểm tra container Keycloak (:8080).',
        cause: e,
        stackTrace: s,
      );
    }
  }

  Future<AuthToken?> refresh(String refreshToken) async {
    try {
      final result = await _appAuth.token(
        TokenRequest(
          _config.oidcClientId,
          _config.oidcRedirectUri,
          discoveryUrl: _discoveryUrl,
          refreshToken: refreshToken,
          grantType: GrantType.refreshToken,
          scopes: _scopes,
          allowInsecureConnections: !_config.isProd,
        ),
      );
      return _toToken(result);
    } catch (e, s) {
      AppLogger.w('Refresh token không thành công: $e', tag: 'Oidc');
      AppLogger.d('$s', tag: 'Oidc');
      return null;
    }
  }

  Future<void> signOut({String? idToken}) async {
    try {
      await _appAuth.endSession(
        EndSessionRequest(
          idTokenHint: idToken,
          discoveryUrl: _discoveryUrl,
          postLogoutRedirectUrl: _config.oidcRedirectUri,
          allowInsecureConnections: !_config.isProd,
        ),
      );
    } catch (e) {
      AppLogger.w('Keycloak end-session lỗi (bỏ qua để vẫn thoát cục bộ): $e',
          tag: 'Oidc');
    }
  }

  UserProfile? profileFromIdToken(String idToken) {
    if (idToken.isEmpty) return null;
    final claims = Jwt.decodePayload(idToken);
    if (claims.isEmpty) return null;
    final profile = UserProfile.fromOidcClaims(claims);
    return profile.subject.isEmpty ? null : profile;
  }

  AuthToken _toToken(TokenResponse response) {
    final accessToken = response.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw const Failure(
        kind: FailureKind.server,
        message: 'Keycloak không trả về access token.',
      );
    }
    return AuthToken(
      accessToken: accessToken,
      refreshToken: response.refreshToken ?? '',
      idToken: response.idToken ?? '',
      expiresAt: response.accessTokenExpirationDateTime ??
          DateTime.now().add(const Duration(minutes: 15)),
      tokenType: response.tokenType ?? 'Bearer',
    );
  }

  Failure _mapPlatformError(
    FlutterAppAuthPlatformException e,
    StackTrace stackTrace,
  ) {
    final details = e.platformErrorDetails;
    final message = switch (details.error) {
      FlutterAppAuthOAuthError.invalidClient ||
      FlutterAppAuthOAuthError.unauthorizedClient =>
        'Client neoncoin-mobile chưa được cấu hình đúng trên Keycloak.',
      FlutterAppAuthOAuthError.invalidScope =>
        'Scope OIDC yêu cầu không hợp lệ.',
      _ =>
        'Không kết nối được máy chủ Keycloak (${_config.oidcIssuer}). Hãy kiểm tra Docker & adb reverse.',
    };
    return Failure(
      kind: FailureKind.unauthorized,
      message: message,
      code: details.error,
      cause: e,
      stackTrace: stackTrace,
    );
  }
}

import '../../../core/utils/json_x.dart';

/// Bộ token OIDC nhận từ Keycloak (Authorization Code + PKCE).
class AuthToken {
  const AuthToken({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    this.idToken = '',
    this.tokenType = 'Bearer',
  });

  factory AuthToken.fromJson(Map<String, dynamic> json) {
    final expiresIn = json.intVal(['expiresIn', 'expires_in']);
    return AuthToken(
      accessToken: json.str(['accessToken', 'access_token', 'token']),
      refreshToken: json.str(['refreshToken', 'refresh_token']),
      expiresAt: json.date(['expiresAt', 'expires_at']) ??
          DateTime.now().add(
            Duration(seconds: expiresIn > 0 ? expiresIn : 900),
          ),
      idToken: json.str(['idToken', 'id_token']),
      tokenType: json.str(['tokenType', 'token_type'], fallback: 'Bearer'),
    );
  }

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;
  final String idToken;
  final String tokenType;

  bool get isValid => accessToken.isNotEmpty && !isExpired;

  /// Coi như hết hạn sớm 45 giây để chủ động refresh trước khi gửi request.
  bool get isExpired =>
      DateTime.now().isAfter(expiresAt.subtract(const Duration(seconds: 45)));

  bool get canRefresh => refreshToken.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt.toIso8601String(),
        'idToken': idToken,
        'tokenType': tokenType,
      };
}

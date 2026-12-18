import '../../../core/utils/json_x.dart';

/// Hồ sơ người dùng xác thực từ `GET /api/v1/me` (hoặc tạm dựng từ `id_token`).
class UserProfile {
  const UserProfile({
    required this.id,
    required this.issuer,
    required this.subject,
    this.username,
    this.email,
    this.role = 'trader',
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json.str(['id']),
      issuer: json.str(['issuer', 'iss']),
      subject: json.str(['subject', 'sub']),
      username: json.strOrNull(['username', 'preferred_username', 'name']),
      email: json.strOrNull(['email']),
      role: json.str(['role'], fallback: 'trader'),
    );
  }

  factory UserProfile.fromOidcClaims(Map<String, dynamic> claims) {
    final sub = claims.str(['sub']);
    return UserProfile(
      id: sub,
      issuer: claims.str(['iss']),
      subject: sub,
      username: claims.strOrNull(['preferred_username', 'name']),
      email: claims.strOrNull(['email']),
      role: 'trader',
    );
  }

  final String id;
  final String issuer;
  final String subject;
  final String? username;
  final String? email;
  final String role;

  String get displayName {
    if (username != null && username!.isNotEmpty) return username!;
    if (email != null && email!.isNotEmpty) return email!;
    return subject.isNotEmpty ? subject : 'NeonCoin Trader';
  }
}

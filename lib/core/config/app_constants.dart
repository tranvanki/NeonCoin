/// Hằng số dùng chung. Khoá lưu trữ gom hết ở đây để tránh gõ lặp chuỗi.
class AppConstants {
  const AppConstants._();

  // --- HTTP header ------------------------------------------------------
  static const String headerAuthorization = 'Authorization';
  static const String headerIdempotencyKey = 'Idempotency-Key';
  static const String headerDeviceId = 'X-Device-Id';
  static const String headerPlatform = 'X-Platform';
  static const String headerAppVersion = 'X-App-Version';
  static const String headerRequestId = 'X-Request-Id';
  static const String headerLocale = 'X-Locale';

  // --- Quy ước nghiệp vụ ------------------------------------------------
  static const int defaultPageSize = 20;
  static const int maxWatchlistSize = 10;
  static const int otpLength = 6;
  static const Duration otpResendCooldown = Duration(seconds: 60);
  static const Duration searchDebounce = Duration(milliseconds: 400);
  static const Duration cacheTtlShort = Duration(minutes: 5);
  static const Duration cacheTtlLong = Duration(hours: 6);

  // --- SecureStorage (dữ liệu nhạy cảm của phiên đăng nhập) -------------
  static const String kAccessToken = 'neoncoin.auth_token';
  static const String kUserProfile = 'neoncoin.user_profile';

  // --- SharedPreferences (dữ liệu cục bộ không nhạy cảm) ----------------
  static const String kRecentViewedCoins = 'coingecko.recent_viewed';
  static const String kLocale = 'coingecko.locale';
  static const String kThemeMode = 'coingecko.theme_mode';
  static const String kNotificationBadge = 'coingecko.notification';
  static const String kRemoteConfigCache = 'coingecko.remote_config';
  static const String kDeviceId = 'coingecko.device_id';
  static const String kRecentSearch = 'coingecko.recent_search';
  static const String kOnboardingSeen = 'coingecko.onboarding_seen';
}

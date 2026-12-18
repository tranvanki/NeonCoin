import 'package:hhmmobile/core/config/app_flavour.dart';

/// Cấu hình toàn app, nạp 1 lần lúc bootstrap từ `--dart-define`.
///
/// Không đặt bất kỳ secret sàn giao dịch hay client secret nào trong app.
/// Mọi thao tác Binance Spot Testnet đi qua NeonCoin Server (`bffBaseUrl`)
/// có bảo vệ bằng OIDC Bearer token.
class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.apiBaseUrl,
    required this.bffBaseUrl,
    required this.webBaseUrl,
    required this.cdnBaseUrl,
    required this.apiTimeout,
    required this.enableLogging,
    required this.oidcIssuer,
    required this.oidcClientId,
    required this.oidcRedirectUri,
    required this.sentryDsn,
    required this.defaultLocale,
  });

  /// Đọc toàn bộ cấu hình từ compile-time environment.
  factory AppConfig.fromEnvironment() {
    const flavorKey = String.fromEnvironment('FLAVOR', defaultValue: 'dev');
    final flavor = AppFlavor.fromKey(flavorKey);

    return AppConfig(
      flavor: flavor,
      apiBaseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'https://api.coingecko.com/api/v3',
      ),
      bffBaseUrl: const String.fromEnvironment(
        'BFF_BASE_URL',
        defaultValue: 'http://localhost:3000',
      ),
      webBaseUrl: const String.fromEnvironment(
        'WEB_BASE_URL',
        defaultValue: 'https://www.coingecko.com',
      ),
      cdnBaseUrl: const String.fromEnvironment(
        'CDN_BASE_URL',
        defaultValue: 'https://coin-images.coingecko.com/',
      ),
      apiTimeout: const Duration(
        seconds: int.fromEnvironment('API_TIMEOUT_SECONDS', defaultValue: 30),
      ),
      enableLogging: const bool.fromEnvironment(
        'ENABLE_LOGGING',
        defaultValue: !bool.fromEnvironment('dart.vm.product'),
      ),
      oidcIssuer: const String.fromEnvironment(
        'OIDC_ISSUER',
        defaultValue: 'http://localhost:8080/realms/neoncoin-local',
      ),
      oidcClientId: const String.fromEnvironment(
        'OIDC_CLIENT_ID',
        defaultValue: 'neoncoin-mobile',
      ),
      oidcRedirectUri: const String.fromEnvironment(
        'OIDC_REDIRECT_URI',
        defaultValue: 'com.neoncoin.app://oauth2redirect',
      ),
      sentryDsn: const String.fromEnvironment('SENTRY_DSN'),
      defaultLocale: const String.fromEnvironment(
        'DEFAULT_LOCALE',
        defaultValue: 'vi_VN',
      ),
    );
  }

  final AppFlavor flavor;

  /// Base URL CoinGecko API công khai (gọi trực tiếp từ app, kể cả khi BFF tắt).
  final String apiBaseUrl;

  /// Base URL của NeonCoin Server (Node/Express) cho OIDC user, watchlist và lệnh Testnet.
  final String bffBaseUrl;

  /// Base URL web CoinGecko - dùng cho share link và deep link.
  final String webBaseUrl;

  final String cdnBaseUrl;
  final Duration apiTimeout;
  final bool enableLogging;

  /// Keycloak OIDC realm URL (`http://localhost:8080/realms/neoncoin-local`).
  final String oidcIssuer;

  /// Public OIDC client ID (`neoncoin-mobile`), không có client secret.
  final String oidcClientId;

  /// Custom URI scheme nhận redirect PKCE (`com.neoncoin.app://oauth2redirect`).
  final String oidcRedirectUri;

  final String sentryDsn;
  final String defaultLocale;

  bool get isProd => flavor.isProd;
  bool get hasCrashConfig => sentryDsn.isNotEmpty;

  @override
  String toString() =>
      'AppConfig(flavor: ${flavor.key}, coingecko: $apiBaseUrl, bff: $bffBaseUrl)';
}

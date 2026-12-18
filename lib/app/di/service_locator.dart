import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:hhmmobile/core/storage/local_storage.dart';

import '../../core/config/app_config.dart';
import '../../core/config/app_constants.dart';
import '../../core/network/api_client.dart';
import '../../core/network/binance_api_client.dart';
import '../../core/network/dio_api_client.dart';
import '../../core/network/interceptors/app_info_interceptor.dart';
import '../../core/network/interceptors/auth_interceptor.dart';
import '../../core/network/interceptors/retry_interceptor.dart';
import '../../core/network/network_info.dart';
import '../../core/storage/secure_storage.dart';
import '../../core/storage/token_storage.dart';
import '../../core/utils/logger.dart';
import '../../data/repository/auth_repository.dart';
import '../../data/repository/coin_repository.dart';
import '../../data/repository/market_repository.dart';
import '../../data/repository/system_repository.dart';
import '../../data/repository/trade_repository.dart';
import '../../data/repository/watchlist_repository.dart';
import '../../providers/app_state_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coin_list_provider.dart';
import '../../providers/global_provider.dart';
import '../../providers/home_provider.dart';
import '../../providers/market_provider.dart';
import '../../providers/search_provider.dart';
import '../../providers/sell_coin_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../providers/watchlist_provider.dart';
import '../../providers/watchlist_select_provider.dart';
import '../../services/analytics_service.dart';
import '../../services/app_update_service.dart';
import '../../services/crash_service.dart';
import '../../services/deep_link_service.dart';
import '../../services/device_info_service.dart';
import '../../services/navigation_service.dart';
import '../../services/oidc_auth_service.dart';
import '../../services/shared_service.dart';

const String kBffApiClient = 'bff';

final GetIt sl = GetIt.instance;

/// Khởi tạo toàn bộ phụ thuộc. Gọi một lần ở [AppBootstrap] trước `runApp`.
///
/// Hai kênh mạng được tách biệt hoàn toàn:
/// 1. `sl<ApiClient>()` (mặc định): gọi trực tiếp CoinGecko công khai, KHÔNG gắn
///    token và không phụ thuộc NeonCoin Server (server tắt màn hình giá vẫn chạy).
/// 2. `sl<ApiClient>(instanceName: kBffApiClient)`: gọi NeonCoin Server (`/api/v1/*`),
///    tự động gắn OIDC Bearer token và làm mới khi gặp 401.
Future<void> setupDependencies(AppConfig config) async {
  // ----------------------------- Hạ tầng -------------------------------
  sl.registerSingleton<AppConfig>(config);
  AppLogger.enabled = config.enableLogging;

  final localStorage = await LocalStorage.create();
  final secureStorage = SecureStorage();
  final tokenStorage = TokenStorage(secureStorage);
  final deviceInfo = DeviceInfoService(localStorage);
  await deviceInfo.initialize();

  sl.registerSingleton<DeviceInfoService>(deviceInfo);
  sl.registerSingleton<LocalStorage>(localStorage);
  sl.registerSingleton<SecureStorage>(secureStorage);
  sl.registerSingleton<TokenStorage>(tokenStorage);
  sl.registerSingleton<NetworkInfo>(ConnectivityNetworkInfo());
  sl.registerSingleton<NavigationService>(NavigationService());
  sl.registerLazySingleton<DeepLinkService>(
    () => DeepLinkService(config: config, navigation: sl(), analytics: sl()),
  );

  // ------------------------- Theo dõi & thống kê ------------------------
  sl.registerSingleton<AnalyticsService>(const ConsoleAnalyticsService());
  sl.registerSingleton<CrashService>(const ConsoleCrashService());

  AppInfoInterceptor buildAppInfoInterceptor() => AppInfoInterceptor(
        deviceId: deviceInfo.deviceId,
        platform: deviceInfo.platform,
        appVersion: '${deviceInfo.appVersion}+${deviceInfo.buildNumber}',
        localeProvider: () =>
            localStorage.getString(AppConstants.kLocale) ??
            config.defaultLocale,
        requestIdFactory: () =>
            DateTime.now().microsecondsSinceEpoch.toRadixString(36),
      );

  // ---------------------- Kênh 1: CoinGecko Public ----------------------
  final coingeckoClient = DioApiClient(
    config: config,
    baseUrl: config.apiBaseUrl,
  );
  coingeckoClient.addInterceptors([
    buildAppInfoInterceptor(),
    RetryInterceptor(dio: coingeckoClient.raw),
  ]);
  sl.registerSingleton<ApiClient>(coingeckoClient);

  // Client chỉ đọc danh mục mã niêm yết công khai (không API key).
  sl.registerSingleton<BinanceApiClient>(BinanceApiClient());

  // ----------------------- Kênh 2: NeonCoin BFF -------------------------
  sl.registerLazySingleton<OidcAuthService>(
    () => OidcAuthService(config: config),
  );

  final bffApiClient = DioApiClient(
    config: config,
    baseUrl: config.bffBaseUrl,
    enableAuthRefresh: true,
  );
  bffApiClient.addInterceptors([
    buildAppInfoInterceptor(),
    AuthInterceptor(
      tokenProvider: tokenStorage.currentAccessToken,
      onRefresh: () => sl<AuthRepository>().refreshSession(),
      onSessionExpired: () {
        if (sl.isRegistered<AuthProvider>()) {
          sl<AuthProvider>().onSessionExpired();
        }
      },
      retryClient: () => bffApiClient.retryDio,
    ),
  ]);
  sl.registerSingleton<ApiClient>(bffApiClient, instanceName: kBffApiClient);

  // ------------------------------ Repository -----------------------------
  sl.registerLazySingleton<SystemRepository>(
    () => SystemRepository(storage: sl()),
  );
  sl.registerLazySingleton<CoinRepository>(
    () => CoinRepository(apiClient: sl(), binance: sl()),
  );
  sl.registerLazySingleton<MarketRepository>(
    () => MarketRepository(apiClient: sl(), binanceApiClient: sl()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepository(
      oidc: sl(),
      tokenStorage: sl(),
      api: sl<ApiClient>(instanceName: kBffApiClient),
    ),
  );
  sl.registerLazySingleton<WatchlistRepository>(
    () => WatchlistRepository(
      api: sl<ApiClient>(instanceName: kBffApiClient),
    ),
  );
  sl.registerLazySingleton<TradeRepository>(
    () => TradeRepository(
      api: sl<ApiClient>(instanceName: kBffApiClient),
    ),
  );

  // ------------------------------- Service -------------------------------
  sl.registerLazySingleton<ShareService>(() => ShareService(config));
  sl.registerLazySingleton<AppUpdateService>(() => AppUpdateService(sl()));

  // ------------------------------ Provider -------------------------------
  sl.registerLazySingleton<AppStateProvider>(
    () => AppStateProvider(
      storage: sl(),
      systemRepository: sl(),
      networkInfo: sl(),
    ),
  );

  sl.registerLazySingleton<WalletProvider>(
    () => WalletProvider(
      tradeRepository: sl(),
      marketRepository: sl(),
    ),
  );

  late final AuthProvider authProvider;
  late final WatchListProvider watchListProvider;

  watchListProvider = WatchListProvider(
    repository: sl(),
    storage: sl(),
    watchlistRepository: sl(),
    isAuthenticated: () => authProvider.isAuthenticated,
  );

  authProvider = AuthProvider(
    authRepository: sl(),
    tokenStorage: sl(),
    localStorage: sl(),
    analytics: sl(),
    crash: sl(),
    onAuthenticatedSync: () async {
      await watchListProvider.syncOnLogin();
      unawaited(sl<WalletProvider>().loadDashboard());
    },
    onLogoutCleanup: () async {
      await watchListProvider.handleLogout();
      sl<WalletProvider>().clearOnLogout();
    },
  );

  sl.registerSingleton<WatchListProvider>(watchListProvider);
  sl.registerSingleton<AuthProvider>(authProvider);

  sl.registerFactory<SearchProvider>(
    () => SearchProvider(coinRepo: sl(), storage: sl(), analytics: sl()),
  );
  sl.registerFactory<CoinListProvider>(
    () => CoinListProvider(repository: sl()),
  );
  sl.registerFactory<MarketProvider>(() => MarketProvider(repository: sl()));
  sl.registerFactory<GlobalProvider>(() => GlobalProvider(repository: sl()));
  sl.registerFactory<HomeProvider>(() => HomeProvider(repository: sl()));
  sl.registerFactory<SellCoinProvider>(
    () => SellCoinProvider(repository: sl()),
  );
  sl.registerFactory<WatchlistSelectProvider>(
    () => WatchlistSelectProvider(coinRepo: sl(), marketRepo: sl()),
  );
}

/// Dọn toàn bộ đăng ký — chỉ dùng trong test.
Future<void> resetDependencies() => sl.reset();

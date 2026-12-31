import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hhmmobile/app/di/service_locator.dart';
import 'package:hhmmobile/core/storage/local_storage.dart';
import 'package:hhmmobile/data/model/crypto/coin_market.dart';
import 'package:hhmmobile/data/repository/trade_repository.dart';
import 'package:hhmmobile/providers/app_state_provider.dart';
import 'package:hhmmobile/providers/sell_coin_provider.dart';
import 'package:hhmmobile/services/navigation_service.dart';
import 'package:hhmmobile/views/screens/account/account_screen.dart';
import 'package:hhmmobile/views/screens/coin/coin_detail.dart';
import 'package:hhmmobile/views/screens/coin/sell_coin_screen.dart';
import 'package:hhmmobile/views/screens/order/order_history_screen.dart';
import 'package:hhmmobile/views/screens/search/search_screen.dart';
import 'package:hhmmobile/views/screens/watchlist/watchlist_select.dart';
import 'package:provider/provider.dart';
import 'package:hhmmobile/views/screens/globalStats/global_screen.dart';
import 'package:hhmmobile/views/screens/home_screen.dart';
import 'package:hhmmobile/views/screens/main/main_shell.dart';
import 'package:hhmmobile/views/screens/market/market_screen.dart';
import 'package:hhmmobile/views/screens/onBoarding/onboarding_screen.dart';
import 'package:hhmmobile/views/screens/settings/settings_screen.dart';
import 'package:hhmmobile/views/screens/splash/splash_screen.dart';
import 'package:hhmmobile/views/screens/watchlist/watchlist_screen.dart';
import '../../providers/watchlist_select_provider.dart';

import '../../core/config/app_constants.dart';
import 'app_routes.dart';

/// Cấu hình điều hướng toàn app.
///
/// Bốn tab chính (home · watchlist · market · global) nằm trong
/// [StatefulShellRoute.indexedStack] nên mỗi tab giữ stack riêng.
/// Các màn hình đi sâu (chi tiết coin, tìm kiếm...) đẩy lên root navigator
/// để che bottom nav.
class AppRouter {
  const AppRouter._();

  static final GlobalKey<NavigatorState> _shellKey = GlobalKey<NavigatorState>(
    debugLabel: 'shell',
  );

  static GoRouter create({
    required NavigationService navigation,
    required AppStateProvider appState,
    required LocalStorage storage,
  }) {
    final router = GoRouter(
      navigatorKey: navigation.rootNavigatorKey,
      initialLocation: AppRoutes.home,
      debugLogDiagnostics: false,

      // Router rebuild khi trạng thái đăng nhập hoặc cấu hình đổi, để
      // redirect bên dưới chạy lại.
      refreshListenable: Listenable.merge([appState]),

      redirect: (context, state) {
        final location = state.matchedLocation;

        // 1. Bảo trì / bắt buộc cập nhật chặn mọi thứ.
        if (appState.isMaintenance && location != AppRoutes.maintenance) {
          return AppRoutes.maintenance;
        }
        if (!appState.isMaintenance && location == AppRoutes.maintenance) {
          return AppRoutes.home;
        }

        // 2. Onboarding chỉ hiện một lần.
        final seenOnboarding = storage.getBool(AppConstants.kOnboardingSeen);
        if (!seenOnboarding &&
            location != AppRoutes.onboarding &&
            !location.startsWith('/auth')) {
          return AppRoutes.onboarding;
        }

        return null;
      },

      errorBuilder: (context, state) => PlaceholderScreen(
        title: 'Không tìm thấy trang',
        note: 'Đường dẫn ${state.uri} không tồn tại trong ứng dụng.',
      ),

      routes: [
        // ---------------------- Ngoài shell --------------------------
        // Bootstrap đã chờ xong DI và phiên đăng nhập trước `runApp`, nên
        // splash native che toàn bộ giai đoạn đó. Route này giữ lại cho các
        // luồng cần hiện lại màn chờ (ví dụ đăng xuất rồi khởi tạo lại).

        GoRoute(
          path: AppRoutes.splash,
          builder: (context, state) => const SplashScreen(),
        ),

        GoRoute(
          path: AppRoutes.onboarding,
          builder: (context, state) => const OnboardingScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const AccountScreen(),
        ),
        GoRoute(
          path: AppRoutes.search,
          builder: (_, __) => const SearchScreen(),
        ),
        GoRoute(
          path: AppRoutes.coinDetail,
          builder: (context, state) {
            final coinId = state.pathParameters['id'] ?? '';
            final coin = state.extra is CoinMarketModel
                ? state.extra as CoinMarketModel
                : null;
            return CoinDetailScreen(coinId: coinId, initialCoin: coin);
          },
        ),
        GoRoute(
          path: AppRoutes.coinSell,
          builder: (context, state) {
            final coin = state.extra is CoinMarketModel
                ? state.extra as CoinMarketModel
                : null;
            if (coin == null) {
              return const PlaceholderScreen(
                title: 'Thiếu dữ liệu coin',
                note: 'Vui lòng mở màn hình giao dịch từ trang chi tiết coin.',
              );
            }
            final sideParam =
                (state.uri.queryParameters['side'] ?? '').toLowerCase();
            final initialSide =
                sideParam == 'buy' ? TradeSide.buy : TradeSide.sell;
            return ChangeNotifierProvider<SellCoinProvider>(
              create: (_) => SellCoinProvider(
                repository: sl<TradeRepository>(),
                initialSide: initialSide,
              ),
              child: SellCoinScreen(coin: coin, initialSide: initialSide),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.orders,
          builder: (context, state) => const OrderHistoryScreen(),
        ),
        GoRoute(
          path: AppRoutes.global,
          builder: (context, state) => const GlobalScreen(),
        ),
        GoRoute(
          path: AppRoutes.settings,
          builder: (context, state) => const SettingsScreen(),
        ),
        // GoRoute(
        //   path: AppRoutes.accountTab,
        //   builder: (context, state) => const AccountScreen(),
        // ),
        GoRoute(
          path: AppRoutes.watchlistSelect,
          // Provider sống theo route: mở lại là một danh sách tick mới, đóng
          // màn hình thì dispose luôn (huỷ request còn đang chạy).
          builder: (context, state) =>
              ChangeNotifierProvider<WatchlistSelectProvider>(
            create: (_) => sl<WatchlistSelectProvider>(),
            child: const WatchlistSelect(),
          ),
        ),

        // GoRoute(
        //   path: AppRoutes.support,
        //   builder: (context, state) => const SupportScreen(),
        // ),

        // GoRoute(
        //   path: AppRoutes.webview,
        //   builder: (context, state) => AppWebViewScreen(
        //     url: state.uri.queryParameters['url'] ?? '',
        //     title: state.uri.queryParameters['title'] ?? '',
        //   ),
        // ),

        // ------------------------- 4 tab chính ------------------------
        // Thứ tự branch PHẢI khớp BottomNavigationBar trong MainShell:
        // 0 home · 1 watchlist · 2 market · 3 global.
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              navigatorKey: _shellKey,
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  builder: (context, state) => const HomeScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.watchlist,
                  builder: (context, state) => const WatchlistScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.market,
                  builder: (context, state) => const MarketScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.account,
                  builder: (context, state) => const AccountScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    navigation.attach(router);
    return router;
  }
}

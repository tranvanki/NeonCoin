import 'package:hhmmobile/core/storage/local_storage.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../core/config/app_config.dart';
import '../../providers/app_state_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coin_list_provider.dart';
import '../../providers/global_provider.dart';
import '../../providers/home_provider.dart';
import '../../providers/market_provider.dart';
import '../../providers/search_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../providers/watchlist_provider.dart';
import '../../services/app_update_service.dart';
import '../../services/deep_link_service.dart';
import '../../services/shared_service.dart';
import 'service_locator.dart';

/// Danh sách provider cấp cho cây widget toàn ứng dụng.
List<SingleChildWidget> buildAppProviders() => [
      // --- Hạ tầng chỉ đọc ----------------------------------------------
      Provider<AppConfig>.value(value: sl<AppConfig>()),
      Provider<LocalStorage>.value(value: sl<LocalStorage>()),
      Provider<ShareService>.value(value: sl<ShareService>()),
      Provider<AppUpdateService>.value(value: sl<AppUpdateService>()),
      Provider<DeepLinkService>.value(value: sl<DeepLinkService>()),

      // --- App-scoped (phiên OIDC, đồng bộ Watchlist, Ví Demo) ----------
      ChangeNotifierProvider<AppStateProvider>.value(
        value: sl<AppStateProvider>(),
      ),
      ChangeNotifierProvider<AuthProvider>.value(
        value: sl<AuthProvider>(),
      ),
      ChangeNotifierProvider<WatchListProvider>.value(
        value: sl<WatchListProvider>(),
      ),
      ChangeNotifierProvider<WalletProvider>.value(
        value: sl<WalletProvider>(),
      ),

      // --- Screen-scoped --------------------------------------------------
      ChangeNotifierProvider<SearchProvider>(
        create: (_) => sl<SearchProvider>(),
      ),
      ChangeNotifierProvider<CoinListProvider>(
        create: (_) => sl<CoinListProvider>(),
      ),
      ChangeNotifierProvider<MarketProvider>(
        create: (_) => sl<MarketProvider>(),
      ),
      ChangeNotifierProvider<GlobalProvider>(
        create: (_) => sl<GlobalProvider>(),
      ),
      ChangeNotifierProvider<HomeProvider>(
        create: (_) => sl<HomeProvider>(),
      ),
    ];

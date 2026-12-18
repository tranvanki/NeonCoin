import 'package:flutter_test/flutter_test.dart';
import 'package:hhmmobile/core/config/app_constants.dart';
import 'package:hhmmobile/core/network/api_client.dart';
import 'package:hhmmobile/core/result/result.dart';
import 'package:hhmmobile/core/storage/local_storage.dart';
import 'package:hhmmobile/core/storage/secure_storage.dart';
import 'package:hhmmobile/core/storage/token_storage.dart';
import 'package:hhmmobile/data/model/auth/user_profile.dart';
import 'package:hhmmobile/data/repository/auth_repository.dart';
import 'package:hhmmobile/data/repository/watchlist_repository.dart';
import 'package:hhmmobile/providers/auth_provider.dart';
import 'package:hhmmobile/providers/watchlist_provider.dart';
import 'package:hhmmobile/services/analytics_service.dart';
import 'package:hhmmobile/services/crash_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_market_repository.dart';

class _InMemoryWatchlistServer extends Fake implements WatchlistRepository {
  String activeUser = 'alice';
  final Map<String, List<String>> db = {
    'alice': ['bitcoin', 'ethereum'],
    'bob': ['cardano'],
  };
  final List<String> putCalls = [];

  @override
  Future<Result<List<String>>> getWatchlistIds({
    ApiCancelToken? cancelToken,
  }) async =>
      Ok(List<String>.of(db[activeUser] ?? const []));

  @override
  Future<Result<Unit>> addCoin(
    String coinId, {
    ApiCancelToken? cancelToken,
  }) async {
    putCalls.add('$activeUser:$coinId');
    final list = db.putIfAbsent(activeUser, () => <String>[]);
    if (!list.contains(coinId)) list.add(coinId);
    return const Ok(unit);
  }

  @override
  Future<Result<Unit>> removeCoin(
    String coinId, {
    ApiCancelToken? cancelToken,
  }) async {
    db[activeUser]?.remove(coinId);
    return const Ok(unit);
  }
}

class _FakeSecureStorage extends Fake implements SecureStorage {
  final Map<String, String> store = {};

  @override
  Future<String?> read(String key) async => store[key];

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      store.remove(key);
    } else {
      store[key] = value;
    }
  }

  @override
  Future<void> delete(String key) async => store.remove(key);
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  _FakeAuthRepository(this.tokens);

  final TokenStorage tokens;
  UserProfile nextUser = const UserProfile(
    id: 'u-alice',
    issuer: 'http://localhost:8080/realms/neoncoin-local',
    subject: 'sub-alice',
    username: 'demo_alice',
  );

  @override
  Future<Result<UserProfile>> signIn() async => Ok(nextUser);

  @override
  Future<Result<Unit>> signOut() async {
    await tokens.clear();
    return const Ok(unit);
  }
}

void main() {
  group('Watchlist first-login merge & multi-user isolation', () {
    test(
        'merges guest local coins into server without duplicates, prevents leakage across users, and preserves local recent searches/settings on logout',
        () async {
      SharedPreferences.setMockInitialValues({
        'watchlist_coin_ids': ['bitcoin', 'solana'],
        AppConstants.kRecentSearch: ['btc', 'sol'],
        AppConstants.kThemeMode: 'dark',
      });

      final prefs = await SharedPreferences.getInstance();
      final localStorage = LocalStorage(prefs);
      await localStorage.saveRecentViewedToken({'id': 'bitcoin', 'symbol': 'btc'});

      final allCoins = [
        coin('bitcoin', rank: 1, price: 65000),
        coin('ethereum', rank: 2, price: 3200),
        coin('solana', rank: 5, price: 150),
        coin('cardano', rank: 9, price: 0.45),
      ];
      final marketRepo = FakeMarketRepository()
        ..marketsHandler = (_, ids) => Ok(
              ids == null
                  ? allCoins
                  : allCoins.where((c) => ids.contains(c.id)).toList(),
            );

      final serverWatchlist = _InMemoryWatchlistServer();
      final tokenStorage = TokenStorage(_FakeSecureStorage());
      final authRepo = _FakeAuthRepository(tokenStorage);

      late AuthProvider authProvider;
      late WatchListProvider watchListProvider;

      watchListProvider = WatchListProvider(
        repository: marketRepo,
        storage: localStorage,
        watchlistRepository: serverWatchlist,
        isAuthenticated: () => authProvider.isAuthenticated,
      );

      authProvider = AuthProvider(
        authRepository: authRepo,
        tokenStorage: tokenStorage,
        localStorage: localStorage,
        analytics: const ConsoleAnalyticsService(),
        crash: const ConsoleCrashService(),
        onAuthenticatedSync: watchListProvider.syncOnLogin,
        onLogoutCleanup: watchListProvider.handleLogout,
      );

      addTearDown(watchListProvider.dispose);
      addTearDown(authProvider.dispose);

      // 1. Alice signs in: guest [bitcoin, solana] merges with Alice server [bitcoin, ethereum]
      serverWatchlist.activeUser = 'alice';
      final aliceOk = await authProvider.signIn();
      expect(aliceOk, isTrue);

      // Deduplicated union: bitcoin was already on server, so PUT is only called for solana!
      expect(serverWatchlist.putCalls, equals(['alice:solana']));
      expect(
        watchListProvider.watchlistIds,
        equals(['bitcoin', 'ethereum', 'solana']),
      );
      // Local guest watchlist MUST be cleared after merge!
      expect(localStorage.getWatchlistIds(), isEmpty);

      // 2. Alice logs out: tokens and watchlist cleared, but recent searches/views & theme remain local!
      await authProvider.logout();
      expect(authProvider.isAuthenticated, isFalse);
      expect(watchListProvider.watchlistIds, isEmpty);
      expect(
        localStorage.getStringList(AppConstants.kRecentSearch),
        equals(['btc', 'sol']),
      );
      expect(localStorage.getRecentViewedTokensRaw(), hasLength(1));
      expect(localStorage.getString(AppConstants.kThemeMode), equals('dark'));

      // 3. Bob signs in on the same device: receives ONLY Bob's server watchlist [cardano], zero leakage from Alice!
      serverWatchlist.activeUser = 'bob';
      authRepo.nextUser = const UserProfile(
        id: 'u-bob',
        issuer: 'http://localhost:8080/realms/neoncoin-local',
        subject: 'sub-bob',
        username: 'demo_bob',
      );
      final bobOk = await authProvider.signIn();
      expect(bobOk, isTrue);
      expect(watchListProvider.watchlistIds, equals(['cardano']));
      expect(serverWatchlist.putCalls, equals(['alice:solana']));
    });
  });
}

import 'package:hhmmobile/core/error/failure.dart';
import 'package:hhmmobile/core/network/api_client.dart';
import 'package:hhmmobile/core/storage/local_storage.dart';
import 'package:hhmmobile/data/model/crypto/coin_market.dart';
import 'package:hhmmobile/data/repository/market_repository.dart';
import 'package:hhmmobile/data/repository/watchlist_repository.dart';
import 'package:hhmmobile/providers/base_view_model.dart';

/// ViewModel Tab 2 "Theo dõi":
/// - Khi chưa đăng nhập: lưu danh sách CoinGecko ID trên `LocalStorage` của máy.
/// - Khi đăng nhập lần đầu: gộp (union merge) danh sách trên máy lên PostgreSQL
///   qua `WatchlistRepository` không trùng coin, xoá bản tạm trên máy để không
///   lẫn dữ liệu giữa các tài khoản, rồi lấy server làm nguồn chính.
/// - Giá và biến động 24h luôn gọi trực tiếp từ CoinGecko (`MarketRepository.getMarkets`).
class WatchListProvider extends BaseViewModel {
  WatchListProvider({
    required MarketRepository repository,
    required LocalStorage storage,
    WatchlistRepository? watchlistRepository,
    bool Function()? isAuthenticated,
  })  : _marketRepo = repository,
        _storage = storage,
        _watchlistRepo = watchlistRepository,
        _isAuthenticated = isAuthenticated ?? (() => false),
        _watchlistIds = List.unmodifiable(storage.getWatchlistIds());

  final MarketRepository _marketRepo;
  final LocalStorage _storage;
  final WatchlistRepository? _watchlistRepo;
  final bool Function() _isAuthenticated;

  List<CoinMarketModel> _market = const [];
  List<String> _watchlistIds = const [];
  ApiCancelToken? _cancelToken;
  bool _initialized = false;

  List<CoinMarketModel> get market => _market;
  List<String> get watchlistIds => _watchlistIds;
  bool get _useServer => _isAuthenticated() && _watchlistRepo != null;
  bool isWatching(String coinId) => _watchlistIds.contains(coinId);

  Future<void> init() async {
    if (_initialized || isLoading) return;
    await load();
  }

  /// Được [AuthProvider] gọi ngay sau khi đăng nhập OIDC thành công:
  /// gộp watchlist cục bộ trên máy với watchlist server , rồi
  /// xoá danh sách khách trên máy để tài khoản khác đăng nhập sau không bị lẫn.
  Future<void> syncOnLogin() async {
    final remote = _watchlistRepo;
    if (remote == null || !_isAuthenticated()) return;

    final guestIds = _storage
        .getWatchlistIds()
        .map((id) => id.trim().toLowerCase())
        .where((id) => id.isNotEmpty)
        .toList();

    final serverRes = await remote.getWatchlistIds();
    if (serverRes.isErr) {
      setFailure(serverRes.failureOrNull!, asScreenError: false);
      return;
    }

    final serverIds = serverRes.dataOrNull ?? const <String>[];
    final seen = <String>{...serverIds};
    final missingOnServer = <String>[];
    for (final guestId in guestIds) {
      if (seen.add(guestId)) {
        missingOnServer.add(guestId);
      }
    }

    for (final coinId in missingOnServer) {
      final putRes = await remote.addCoin(coinId);
      if (putRes.isErr) {
        setFailure(putRes.failureOrNull!, asScreenError: false);
        return;
      }
    }

    // Gộp hoàn tất lên PostgreSQL -> xoá watchlist tạm của khách trên máy
    // để đảm bảo nếu đăng xuất rồi đăng nhập tài khoản khác sẽ không lẫn coin.
    await _storage.clearWatchlist();

    final merged = <String>[...serverIds, ...missingOnServer];
    _watchlistIds = List.unmodifiable(merged);
    _initialized = true;

    if (_watchlistIds.isEmpty) {
      _market = const [];
      setState(ViewState.empty);
      return;
    }
    await _loadMarketPrices();
  }

  /// Được [AuthProvider] gọi khi đăng xuất: xoá sạch danh sách tài khoản trên RAM và máy.
  Future<void> handleLogout() async {
    _cancelToken?.cancel('logout');
    await _storage.clearWatchlist();
    _watchlistIds = const [];
    _market = const [];
    _initialized = true;
    setState(ViewState.empty);
  }

  Future<void> load() async {
    _initialized = true;
    if (_useServer) {
      final serverRes = await _watchlistRepo!.getWatchlistIds();
      if (serverRes.isErr) {
        setFailure(serverRes.failureOrNull!);
        return;
      }
      _watchlistIds = List.unmodifiable(serverRes.dataOrNull ?? const []);
    } else {
      _watchlistIds = List.unmodifiable(_storage.getWatchlistIds());
    }

    if (_watchlistIds.isEmpty) {
      _market = const [];
      setState(ViewState.empty);
      return;
    }

    await _loadMarketPrices();
  }

  Future<void> _loadMarketPrices() async {
    _cancelToken?.cancel('reload');
    final cancelToken = ApiCancelToken();
    _cancelToken = cancelToken;
    await runInitial<List<CoinMarketModel>>(
      () => _marketRepo.getMarkets(
        coinIds: _watchlistIds,
        cancelToken: cancelToken,
      ),
      onData: _setMarket,
      isEmpty: (data) => data.isEmpty,
    );
  }

  Future<void> refresh() async {
    if (isBusy) return;
    if (_useServer) {
      final serverRes = await _watchlistRepo!.getWatchlistIds();
      if (serverRes.isErr) {
        setFailure(serverRes.failureOrNull!, asScreenError: false);
        return;
      }
      _watchlistIds = List.unmodifiable(serverRes.dataOrNull ?? const []);
    } else {
      _watchlistIds = List.unmodifiable(_storage.getWatchlistIds());
    }

    if (_watchlistIds.isEmpty) {
      _market = const [];
      setState(ViewState.empty);
      return;
    }

    _cancelToken?.cancel('refresh');
    final cancelToken = ApiCancelToken();
    _cancelToken = cancelToken;
    await runAction<List<CoinMarketModel>>(
      () => _marketRepo.getMarkets(
        coinIds: _watchlistIds,
        cancelToken: cancelToken,
      ),
      onData: (data) {
        _setMarket(data);
        setState(_market.isEmpty ? ViewState.empty : ViewState.ready);
      },
    );
  }

  Future<bool> removeCoin(String coinId) async {
    if (!_watchlistIds.contains(coinId)) return false;
    return toggleCoin(coinId);
  }

  Future<bool> toggleCoin(String coinId) async {
    final normalized = coinId.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    final wasWatching = _watchlistIds.contains(normalized);

    if (_useServer) {
      final res = wasWatching
          ? await _watchlistRepo!.removeCoin(normalized)
          : await _watchlistRepo!.addCoin(normalized);
      if (res.isErr) {
        setFailure(res.failureOrNull!, asScreenError: false);
        return false;
      }
      final next = List<String>.of(_watchlistIds);
      if (wasWatching) {
        next.remove(normalized);
      } else if (!next.contains(normalized)) {
        next.add(normalized);
      }
      _watchlistIds = List.unmodifiable(next);
    } else {
      final isWatchingNow = await _storage.toggleWatchlist(normalized);
      if (isWatchingNow == wasWatching) {
        setFailure(
          const Failure.business('Không thể cập nhật danh sách theo dõi.'),
          asScreenError: false,
        );
        return false;
      }
      _watchlistIds = List.unmodifiable(_storage.getWatchlistIds());
    }

    if (!wasWatching) {
      safeNotify();
      if (_initialized) await refresh();
      return true;
    }

    _market = List.unmodifiable(_market.where((coin) => coin.id != normalized));
    final nextState = _market.isEmpty ? ViewState.empty : ViewState.ready;

    if (_initialized && state != nextState) {
      setState(nextState);
    } else {
      // Danh sách đã thay đổi dù ViewState có thể giữ nguyên.
      safeNotify();
    }
    return true;
  }

  Future<bool> addCoin(List<String> coinIds) async {
    final cleaned = coinIds
        .map((id) => id.trim().toLowerCase())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (cleaned.isEmpty) return false;

    if (_useServer) {
      final next = List<String>.of(_watchlistIds);
      for (final id in cleaned) {
        final res = await _watchlistRepo!.addCoin(id);
        if (res.isErr) {
          setFailure(res.failureOrNull!, asScreenError: false);
          return false;
        }
        if (!next.contains(id)) next.add(id);
      }
      _watchlistIds = List.unmodifiable(next);
    } else {
      final saved = await _storage.addWatchlistIds(cleaned);
      if (!saved) {
        setFailure(
          const Failure.business('Không thể lưu danh sách theo dõi.'),
          asScreenError: false,
        );
        return false;
      }
      _watchlistIds = List.unmodifiable(_storage.getWatchlistIds());
    }

    safeNotify();
    if (_initialized) await refresh();
    return true;
  }

  void _setMarket(List<CoinMarketModel> data) {
    final byId = {for (final coin in data) coin.id: coin};
    _market = List.unmodifiable(
      _watchlistIds.map((id) => byId[id]).whereType<CoinMarketModel>(),
    );
  }

  @override
  void dispose() {
    _cancelToken?.cancel('dispose');
    super.dispose();
  }
}

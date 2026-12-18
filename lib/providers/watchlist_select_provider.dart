import 'dart:async';

import '../core/config/app_constants.dart';
import '../core/network/api_client.dart';
import '../core/utils/debouncer.dart';
import '../data/model/crypto/coin_market.dart';
import '../data/repository/coin_repository.dart';
import '../data/repository/market_repository.dart';
import 'base_view_model.dart';

/// ViewModel cho màn Chọn coin theo dõi:
/// - Mặc định: phân trang `/coins/markets` (100 coin/trang) theo vốn hóa giảm dần.
/// - Khi gõ tìm kiếm: lọc tức thì trên RAM + debounce gọi `/search` và xếp hạng độ khớp.
/// - Luôn lọc qua whitelist Binance Spot USDT để tự động loại bỏ coin rác/coin giả mạo.
class WatchlistSelectProvider extends BaseViewModel {
  WatchlistSelectProvider({
    required CoinRepository coinRepo,
    required MarketRepository marketRepo,
  })  : _coinRepo = coinRepo,
        _marketRepo = marketRepo;

  final CoinRepository _coinRepo;
  final MarketRepository _marketRepo;

  static const int _perPage = 100;
  static const int _maxPages = 5;

  final Debouncer _debouncer = Debouncer(AppConstants.searchDebounce);
  ApiCancelToken? _browseCancel;
  ApiCancelToken? _searchCancel;

  Set<String> _binanceSymbols = const {};
  final List<SelectableCoin> _pagedCoins = [];
  final Set<String> _seenBrowseSymbols = {};
  List<SelectableCoin> _searchResults = const [];

  int _page = 1;
  bool _hasMore = true;
  bool _isSearching = false;
  String _query = '';

  String get query => _query;
  bool get hasQuery => _query.isNotEmpty;
  bool get hasMore => !hasQuery && _hasMore;
  bool get isSearching => _isSearching;

  /// Đang tìm kiếm thì trả kết quả search, ngược lại trả danh sách trang đã nạp.
  List<SelectableCoin> get coins => hasQuery ? _searchResults : _pagedCoins;

  Future<void> init() async {
    if (state != ViewState.idle) return;
    await loadFirstPage();
  }

  Future<void> load() => init();

  Future<void> loadFirstPage() async {
    _browseCancel?.cancel('reload');
    final token = ApiCancelToken();
    _browseCancel = token;

    _page = 1;
    _hasMore = true;
    _pagedCoins.clear();
    _seenBrowseSymbols.clear();

    await runInitial<List<CoinMarketModel>>(
      () async {
        _binanceSymbols =
            await _coinRepo.getBinanceWhitelist(cancelToken: token);
        return _marketRepo.getMarkets(
          page: 1,
          perPage: _perPage,
          cancelToken: token,
        );
      },
      onData: (list) {
        _appendFilteredMarkets(list);
        _hasMore = list.length >= _perPage && _page < _maxPages;
      },
      isEmpty: (_) => _pagedCoins.isEmpty,
    );
  }

  /// Phân trang khi cuộn gần cuối danh sách (chỉ chạy khi không tìm kiếm).
  Future<void> loadMore() async {
    if (hasQuery || !_hasMore || isBusy || isLoading) return;
    final nextPage = _page + 1;
    final token = ApiCancelToken();
    _browseCancel = token;

    await runAction<List<CoinMarketModel>>(
      () => _marketRepo.getMarkets(
        page: nextPage,
        perPage: _perPage,
        cancelToken: token,
      ),
      onData: (list) {
        _page = nextPage;
        _appendFilteredMarkets(list);
        _hasMore = list.length >= _perPage && _page < _maxPages;
      },
    );
  }

  /// Cập nhật từ khóa tìm kiếm (lọc RAM ngay + debounce gọi `/search`).
  void setQuery(String raw) {
    final trimmed = raw.trim();
    if (trimmed == _query) return;
    _query = trimmed;

    _debouncer.cancel();
    _searchCancel?.cancel('new_query');

    if (_query.isEmpty) {
      _isSearching = false;
      _searchResults = const [];
      safeNotify();
      return;
    }

    _searchResults = CoinRepository.rankAndFilterCoins(
      source: _pagedCoins,
      keyword: _query,
      binanceSymbols: _binanceSymbols,
    );
    _isSearching = true;
    safeNotify();

    _debouncer.run(() => unawaited(_performRemoteSearch(_query)));
  }

  Future<void> _performRemoteSearch(String keyword) async {
    final token = ApiCancelToken();
    _searchCancel = token;

    // Đảm bảo đã có whitelist Binance nếu user gõ tìm ngay khi trang 1 chưa xong.
    if (_binanceSymbols.isEmpty) {
      _binanceSymbols = await _coinRepo.getBinanceWhitelist(cancelToken: token);
    }

    final result = await _coinRepo.searchCoins(keyword, cancelToken: token);
    if (isDisposed || keyword != _query) return;

    _isSearching = false;
    result.fold(
      onOk: (remoteCoins) {
        _searchResults = CoinRepository.rankAndFilterCoins(
          source: [..._pagedCoins, ...remoteCoins],
          keyword: keyword,
          binanceSymbols: _binanceSymbols,
        );
      },
      onErr: (_) {
        // Giữ nguyên kết quả lọc cục bộ khi mạng lỗi hoặc bị rate-limit 429.
      },
    );
    safeNotify();
  }

  void _appendFilteredMarkets(List<CoinMarketModel> list) {
    for (final item in list) {
      final sym = item.symbol.toUpperCase();
      if (!CoinRepository.passesBinanceJunkFilter(
        sym,
        item.marketCapRank,
        _binanceSymbols,
      )) {
        continue;
      }
      if (_seenBrowseSymbols.add(sym)) {
        _pagedCoins.add(SelectableCoin.fromMarket(item));
      }
    }
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _browseCancel?.cancel('dispose');
    _searchCancel?.cancel('dispose');
    super.dispose();
  }
}

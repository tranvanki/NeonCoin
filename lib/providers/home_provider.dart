import 'dart:async';

import '../core/network/api_client.dart';
import '../core/network/binance_api_client.dart';
import '../core/utils/logger.dart';
import '../data/model/crypto/binance_ticker.dart';
import '../data/model/crypto/coin_market.dart';
import '../data/model/system/global_stats.dart';
import '../data/repository/market_repository.dart';
import 'base_view_model.dart';

typedef HomeRealtimeQuote = ({double price, double changePercent});

class HomeProvider extends BaseViewModel {
  HomeProvider({required MarketRepository repository})
      : _repository = repository;

  static const int topCount = 3;
  static const _reconnectDelay = Duration(seconds: 5);
  static const _symbolRetryDelay = Duration(seconds: 30);

  final MarketRepository _repository;
  ApiCancelToken? _cancelToken;
  List<CoinMarketModel> _trendingCoins = const [];
  GlobalStats? _global;
  Map<String, HomeRealtimeQuote> _realtimeQuotes = const {};
  BinanceTickerSession? _tickerSession;
  StreamSubscription<BinanceTicker>? _tickerSubscription;
  Timer? _reconnectTimer;
  Timer? _symbolRetryTimer;
  Set<String> _activeSymbols = const {};
  String? _activeStreamKey;
  int _connectionGeneration = 0;
  bool _realtimeEnabled = false;
  bool _isRealtime = false;
  bool _initialized = false;

  List<CoinMarketModel> get trendingCoins => _trendingCoins;
  GlobalStats? get global => _global;
  Map<String, HomeRealtimeQuote> get realtimeQuotes =>
      Map.unmodifiable(_realtimeQuotes);
  bool get isRealtime => _isRealtime;

  Future<void> init() async {
    _realtimeEnabled = true;
    if (_initialized || isLoading) {
      if (_trendingCoins.isNotEmpty) {
        unawaited(_startTickerStream(_trendingCoins));
      }
      return;
    }
    _initialized = true;
    await load();
  }

  Future<void> load() async {
    final token = _newToken('home load');
    unawaited(_loadGlobal(token));
    await runInitial<List<CoinMarketModel>>(
      () => _repository.getMarkets(
        perPage: topCount,
        sparkline: true,
        cancelToken: token,
      ),
      onData: (data) {
        _trendingCoins = List.unmodifiable(data);
        if (_realtimeEnabled && data.isNotEmpty) {
          unawaited(_startTickerStream(data));
        }
      },
      isEmpty: (data) => data.isEmpty,
    );
  }

  Future<void> refresh() async {
    if (isBusy || isLoading) return;
    final token = _newToken('home refresh');
    unawaited(_loadGlobal(token));
    await runAction<List<CoinMarketModel>>(
      () => _repository.getMarkets(
        perPage: topCount,
        sparkline: true,
        cancelToken: token,
      ),
      onData: (data) {
        _trendingCoins = List.unmodifiable(data);
        if (_realtimeEnabled && data.isNotEmpty) {
          unawaited(_startTickerStream(data));
        }
      },
    );
  }

  Future<void> _startTickerStream(List<CoinMarketModel> coins) async {
    final result = await _repository.getBinanceUsdtSymbols(
      cancelToken: _cancelToken,
    );
    if (isDisposed || !_realtimeEnabled) return;

    final failure = result.failureOrNull;
    if (failure != null) {
      if (!failure.isCancelled) {
        AppLogger.w(
          'Không lấy được danh sách symbol Binance: ${failure.message}',
          tag: 'HomeProvider',
        );
        _symbolRetryTimer?.cancel();
        _symbolRetryTimer = Timer(
          _symbolRetryDelay,
          () => unawaited(_startTickerStream(coins)),
        );
      }
      return;
    }

    final supportedSymbols = result.getOrElse(const <String>{});
    final symbols = <String>{
      for (final coin in coins)
        if (supportedSymbols.contains(coin.symbol.toUpperCase()))
          '${coin.symbol.toUpperCase()}USDT',
    };
    if (symbols.isEmpty) {
      _activeSymbols = const {};
      _activeStreamKey = null;
      _reconnectTimer?.cancel();
      await _closeTickerSession();
      _setRealtime(false);
      return;
    }

    final streamKey = (symbols.toList()..sort()).join('/');
    if (streamKey == _activeStreamKey && _tickerSubscription != null) return;

    _symbolRetryTimer?.cancel();
    _activeSymbols = Set.unmodifiable(symbols);
    _activeStreamKey = streamKey;
    await _connectTickerStream();
  }

  Future<void> _connectTickerStream() async {
    final generation = ++_connectionGeneration;
    _reconnectTimer?.cancel();
    await _closeTickerSession();
    if (isDisposed ||
        !_realtimeEnabled ||
        generation != _connectionGeneration) {
      return;
    }

    try {
      final session = _repository.connectBinanceUsdtTickers(_activeSymbols);
      _tickerSession = session;
      await session.ready.timeout(const Duration(seconds: 10));
      if (generation != _connectionGeneration || !_realtimeEnabled) {
        await session.close();
        safeNotify();
        return;
      }
      _tickerSubscription = session.tickers.listen(
        (ticker) => _onTicker(ticker, generation),
        onError: (Object error, StackTrace stackTrace) {
          if (generation != _connectionGeneration) return;
          AppLogger.e(
            'Kết nối Binance WebSocket thất bại',
            tag: 'HomeProvider',
            error: error,
            stackTrace: stackTrace,
          );
          _onTickerStreamEnded(generation);
        },
        onDone: () => _onTickerStreamEnded(generation),
      );
    } on Object catch (error, stackTrace) {
      if (generation != _connectionGeneration) return;
      AppLogger.e(
        'Không thể mở Binance WebSocket',
        tag: 'HomeProvider',
        error: error,
        stackTrace: stackTrace,
      );
      _onTickerStreamEnded(generation);
    }
  }

  void _onTicker(BinanceTicker ticker, int generation) {
    if (generation != _connectionGeneration || !_realtimeEnabled) return;
    final symbol = ticker.symbol.toUpperCase();
    if (!symbol.endsWith('USDT')) return;
    final baseSymbol = symbol.substring(0, symbol.length - 4);
    if (!_trendingCoins.any(
      (coin) => coin.symbol.toUpperCase() == baseSymbol,
    )) {
      return;
    }

    _realtimeQuotes = {
      ..._realtimeQuotes,
      baseSymbol: (
        price: ticker.lastPrice,
        changePercent: ticker.priceChangePercent,
      ),
    };
    if (!_setRealtime(true)) safeNotify();
  }

  ///for(int i = 0; i< 10, i++)

  void _onTickerStreamEnded(int generation) {
    if (generation != _connectionGeneration ||
        !_realtimeEnabled ||
        isDisposed) {
      return;
    }
    _setRealtime(false);
    if (_reconnectTimer?.isActive ?? false) return;
    _reconnectTimer = Timer(
      _reconnectDelay,
      () => unawaited(_connectTickerStream()),
    );
  }

  bool _setRealtime(bool value) {
    if (_isRealtime == value) return false;
    _isRealtime = value;
    safeNotify();
    return true;
  }

  void stopRealtime() {
    _realtimeEnabled = false;
    _connectionGeneration++;
    _reconnectTimer?.cancel();
    _symbolRetryTimer?.cancel();
    _activeSymbols = const {};
    _activeStreamKey = null;
    _setRealtime(false);
    unawaited(_closeTickerSession());
  }

  Future<void> _closeTickerSession() async {
    final subscription = _tickerSubscription;
    _tickerSubscription = null;
    final session = _tickerSession;
    _tickerSession = null;

    if (subscription != null) {
      try {
        await subscription.cancel();
      } on Object catch (error, stackTrace) {
        AppLogger.e(
          'Không thể huỷ subscription Binance',
          tag: 'HomeProvider',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    if (session != null) {
      try {
        await session.close();
      } on Object catch (error, stackTrace) {
        AppLogger.e(
          'Không thể đóng Binance WebSocket',
          tag: 'HomeProvider',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
  }

  Future<void> _loadGlobal(ApiCancelToken token) async {
    final result = await _repository.getGlobalStats(cancelToken: token);
    final data = result.dataOrNull;
    if (isDisposed || data == null) return;
    _global = data;
    safeNotify();
  }

  ApiCancelToken _newToken(String reason) {
    _cancelToken?.cancel(reason);
    return _cancelToken = ApiCancelToken();
  }

  @override
  void dispose() {
    _realtimeEnabled = false;
    _connectionGeneration++;
    _reconnectTimer?.cancel();
    _symbolRetryTimer?.cancel();
    unawaited(_closeTickerSession());
    _cancelToken?.cancel('dispose');
    super.dispose();
  }
}

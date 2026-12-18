import '../core/network/api_client.dart';
import '../data/model/crypto/coin_market.dart';
import '../data/model/trade/trade_order.dart';
import '../data/model/trade/wallet_balance.dart';
import '../data/repository/market_repository.dart';
import '../data/repository/trade_repository.dart';
import 'base_view_model.dart';

/// ViewModel quản lý Ví Demo (Binance Spot Testnet) và Lịch sử Lệnh + Đối chiếu.
///
/// Số lượng coin lấy từ NeonCoin Server (`GET /api/v1/account/balances`),
/// còn tỷ giá quy đổi USD lấy trực tiếp từ CoinGecko (`MarketRepository`).
class WalletProvider extends BaseViewModel {
  WalletProvider({
    required TradeRepository tradeRepository,
    required MarketRepository marketRepository,
  })  : _tradeRepo = tradeRepository,
        _marketRepo = marketRepository;

  final TradeRepository _tradeRepo;
  final MarketRepository _marketRepo;
  ApiCancelToken? _cancelToken;

  WalletSnapshot? _wallet;
  List<TradeOrder> _orders = const [];
  Map<String, double> _usdPriceBySymbol = const {'USDT': 1.0, 'USDC': 1.0};
  String? _reconcilingOrderId;

  WalletSnapshot? get wallet => _wallet;
  List<WalletBalance> get balances => _wallet?.balances ?? const [];
  List<TradeOrder> get orders => _orders;
  String? get reconcilingOrderId => _reconcilingOrderId;

  /// Tổng giá trị ước tính bằng USD của toàn bộ tài sản trong Ví Demo.
  double get totalEstimatedUsd {
    var sum = 0.0;
    for (final b in balances) {
      final price = b.asset == 'USDT' || b.asset == 'USDC' || b.asset == 'BUSD'
          ? 1.0
          : (_usdPriceBySymbol[b.asset] ?? 0.0);
      sum += b.total * price;
    }
    return sum;
  }

  double usdValueOf(WalletBalance balance) {
    if (balance.asset == 'USDT' ||
        balance.asset == 'USDC' ||
        balance.asset == 'BUSD') {
      return balance.total;
    }
    return balance.total * (_usdPriceBySymbol[balance.asset] ?? 0.0);
  }

  /// Tải đồng thời số dư Ví Demo + tỷ giá CoinGecko + danh sách lịch sử lệnh.
  Future<void> loadDashboard() async {
    _cancelToken?.cancel('reload_wallet');
    final token = ApiCancelToken();
    _cancelToken = token;

    await runInitial<WalletSnapshot>(
      () => _tradeRepo.getBalances(cancelToken: token),
      onData: (snapshot) => _wallet = snapshot,
      keepDataOnError: _wallet != null,
    );

    // Tải bảng giá top coin trực tiếp từ CoinGecko để định giá Ví Demo (best-effort).
    final marketRes = await _marketRepo.getMarkets(cancelToken: token);
    if (marketRes.isOk) {
      _updatePriceMap(marketRes.dataOrNull ?? const []);
    }

    await loadOrders();
  }

  Future<void> loadOrders({String? symbol}) async {
    final res = await _tradeRepo.getOrders(limit: 40, symbol: symbol);
    res.fold(
      onOk: (list) {
        _orders = List.unmodifiable(list);
        safeNotify();
      },
      onErr: (err) {
        if (!err.isCancelled) {
          setFailure(err, asScreenError: false);
        }
      },
    );
  }

  /// Gọi `GET /api/v1/orders/:id` để đối chiếu trực tiếp với Binance Testnet
  /// (đặc biệt quan trọng với các lệnh đang ở trạng thái `UNKNOWN` do timeout).
  Future<TradeOrder?> reconcileOrder(String orderId) async {
    _reconcilingOrderId = orderId;
    safeNotify();

    final res = await _tradeRepo.getOrderById(orderId);
    _reconcilingOrderId = null;

    TradeOrder? updated;
    res.fold(
      onOk: (order) {
        updated = order;
        _orders = List.unmodifiable(
          _orders.map((o) => o.id == order.id ? order : o),
        );
      },
      onErr: (err) => setFailure(err, asScreenError: false),
    );
    safeNotify();
    return updated;
  }

  /// Xoá sạch dữ liệu Ví Demo và Lịch sử lệnh trong bộ nhớ khi đăng xuất.
  void clearOnLogout() {
    _cancelToken?.cancel('logout');
    _wallet = null;
    _orders = const [];
    _reconcilingOrderId = null;
    setState(ViewState.idle);
  }

  void _updatePriceMap(List<CoinMarketModel> coins) {
    final next = <String, double>{'USDT': 1.0, 'USDC': 1.0, 'BUSD': 1.0};
    for (final c in coins) {
      final sym = c.symbol.toUpperCase();
      final price = c.currentPrice;
      if (price != null && price > 0 && !next.containsKey(sym)) {
        next[sym] = price;
      }
    }
    _usdPriceBySymbol = next;
    safeNotify();
  }

  @override
  void dispose() {
    _cancelToken?.cancel('dispose');
    super.dispose();
  }
}

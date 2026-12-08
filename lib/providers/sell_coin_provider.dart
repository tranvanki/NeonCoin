// TODO Implement this library.
import '../core/error/failure.dart';
import '../core/network/api_client.dart';
import '../data/model/crypto/coin_market.dart';
import '../data/model/trade/sell_order_result.dart';
import '../data/repository/binance_trade_repository.dart';
import 'base_view_model.dart';

/// ViewModel cho màn hình Bán coin: quản lý loại lệnh, số dư ví, tính tiền nhận về và đặt lệnh.
class SellCoinProvider extends BaseViewModel {
  SellCoinProvider({required BinanceTradeRepository repository})
      : _repository = repository;
  final BinanceTradeRepository _repository;
  ApiCancelToken? _cancelToken;

  SellOrderType _orderType = SellOrderType.market;
  double _availableBalance = 0; // Số dư coin hiện có trong ví Binance
  bool _loadingBalance = false;
  SellOrderResult? _lastOrder; // Lưu kết quả lệnh bán gần nhất vừa thành công
  SellOrderType get orderType => _orderType;
  double get availableBalance => _availableBalance;
  bool get loadingBalance => _loadingBalance;
  SellOrderResult? get lastOrder => _lastOrder;

  /// Đổi giữa bán theo giá thị trường (MARKET) và bán theo giá đặt (LIMIT).
  void setOrderType(SellOrderType type) {
    if (_orderType == type) return;
    _orderType = type;
    safeNotify();
  }

  /// Tải số dư khả dụng của đồng coin đang chọn khi mở màn hình Bán.
  Future<void> loadBalance(String symbol) async {
    _cancelToken?.cancel();
    _cancelToken = ApiCancelToken();
    _loadingBalance = true;
    safeNotify();
    final result = await _repository.getAvailableBalance(
      symbol,
      cancelToken: _cancelToken,
    );
    if (isDisposed) return;
    _loadingBalance = false;
    result.fold(
      onOk: (balance) => _availableBalance = balance,
      onErr: (error) {
        if (!error.isCancelled) {
          setFailure(error, asScreenError: false);
        }
      },
    );
    safeNotify();
  }

  /// Tính ước lượng số USDT sẽ nhận được = số lượng bán × giá.
  double estimateUsdt({
    required double quantity,
    required CoinMarketModel coin,
    double? limitPrice,
  }) {
    final unitPrice = _orderType == SellOrderType.limit
        ? (limitPrice ?? 0)
        : (coin.currentPrice ?? 0);
    return quantity * unitPrice;
  }

  /// Kiểm tra hợp lệ dữ liệu nhập rồi gửi lệnh bán qua Binance API.
  /// Trả về `true` nếu đặt lệnh thành công; nếu lỗi, thông báo nằm ở [failure].
  Future<bool> submitSell({
    required CoinMarketModel coin,
    required String quantityText,
    String? limitPriceText,
    bool isTestOrder = false,
  }) async {
    // 1. Kiểm tra số lượng coin nhập vào.
    final quantity = double.tryParse(quantityText.replaceAll(',', '.').trim());
    if (quantity == null || quantity <= 0) {
      setFailure(
          const Failure.business('Vui lòng nhập số lượng coin lớn hơn 0.'),
          asScreenError: false);
      return false;
    }
    // 2. Chặn bán vượt quá số dư ví (nếu đã tải được số dư).
    if (_availableBalance > 0 && quantity > _availableBalance) {
      setFailure(
          const Failure.business('Số lượng bán vượt quá số dư khả dụng.'));
      return false;
    }
    // 3. Nếu chọn lệnh LIMIT, bắt buộc có giá đặt > 0.
    double? limitPrice;
    if (_orderType == SellOrderType.limit) {
      limitPrice = double.tryParse(
        (limitPriceText ?? '').replaceAll(',', '.').trim(),
      );
      if (limitPrice == null || limitPrice <= 0) {
        setFailure(
            const Failure.business('Vui lòng nhập giá bán (Limit) hợp lệ.'),
            asScreenError: false);
        return false;
      }
    }
// 4. Dùng runAction của BaseViewModel: tự bật/tắt isBusy cho nút loading và gom lỗi về failure.
    final ok = await runAction<SellOrderResult>(
      () => _repository.sellCoin(
        baseAsset: coin.symbol,
        quantity: quantity,
        type: _orderType,
        limitPrice: limitPrice,
        isTestOrder: isTestOrder,
      ),
      onData: (order) => _lastOrder = order,
    );
    // 5. Bán xong thì tải lại số dư mới từ Binance.
    if (ok) await loadBalance(coin.symbol);
    return ok;
  }

// 5. Bán xong thì tải lại số dư mới từ Binance.
  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }
}

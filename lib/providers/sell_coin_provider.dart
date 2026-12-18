import 'dart:math';

import '../core/error/failure.dart';
import '../core/network/api_client.dart';
import '../data/model/crypto/coin_market.dart';
import '../data/model/trade/trade_order.dart';
import '../data/repository/trade_repository.dart';
import 'base_view_model.dart';

/// ViewModel đặt lệnh giao dịch Spot Testnet (hỗ trợ cả Mua & Bán, Market & Limit)
/// thông qua NeonCoin Server kèm quản lý vòng đời `Idempotency-Key`.
class SellCoinProvider extends BaseViewModel {
  SellCoinProvider({
    required TradeRepository repository,
    TradeSide initialSide = TradeSide.sell,
  })  : _repository = repository,
        _side = initialSide;

  final TradeRepository _repository;
  static final Random _secureRandom = Random.secure();
  ApiCancelToken? _cancelToken;

  TradeSide _side;
  SellOrderType _orderType = SellOrderType.market;
  double _availableBalance = 0;
  bool _loadingBalance = false;
  TradeOrder? _lastOrder;
  String? _pendingIdempotencyKey;
  bool _reconcileRequired = false;

  TradeSide get side => _side;
  SellOrderType get orderType => _orderType;
  double get availableBalance => _availableBalance;
  bool get loadingBalance => _loadingBalance;
  TradeOrder? get lastOrder => _lastOrder;
  String? get pendingIdempotencyKey => _pendingIdempotencyKey;
  bool get reconcileRequired => _reconcileRequired;

  /// Tài sản dùng để kiểm tra số dư khả dụng:
  /// - Mua (`BUY`): tiêu tốn `USDT`.
  /// - Bán (`SELL`): tiêu tốn đồng coin cơ sở (`BTC`, `ETH`...).
  String balanceAssetFor(String coinSymbol) =>
      _side == TradeSide.buy ? 'USDT' : coinSymbol.toUpperCase();

  /// Đổi chiều Mua <-> Bán, làm mới khóa chống trùng và tải lại số dư tương ứng.
  void setSide(TradeSide nextSide, {String? coinSymbol}) {
    if (_side == nextSide) return;
    _side = nextSide;
    invalidateDraftKey();
    _availableBalance = 0;
    safeNotify();
    if (coinSymbol != null && coinSymbol.isNotEmpty) {
      loadBalance(coinSymbol);
    }
  }

  /// Đổi giữa Market và Limit, đồng thời hủy khóa nháp cũ vì cấu trúc lệnh đã đổi.
  void setOrderType(SellOrderType type) {
    if (_orderType == type) return;
    _orderType = type;
    invalidateDraftKey();
    safeNotify();
  }

  /// Gọi khi người dùng sửa ô số lượng hoặc giá đặt để lần bấm tiếp theo tạo khóa mới.
  void invalidateDraftKey() {
    _pendingIdempotencyKey = null;
    _reconcileRequired = false;
  }

  /// Sinh hoặc giữ nguyên `Idempotency-Key` hiện hành cho lần gửi lệnh này.
  String ensureIdempotencyKey() =>
      _pendingIdempotencyKey ??= _generateUuidV4();

  /// Tải số dư khả dụng từ Ví Demo (`USDT` nếu đang ở tab Mua, `symbol` nếu đang ở tab Bán).
  Future<void> loadBalance(String coinSymbol) async {
    _cancelToken?.cancel();
    _cancelToken = ApiCancelToken();
    _loadingBalance = true;
    safeNotify();

    final targetAsset = balanceAssetFor(coinSymbol);
    final result = await _repository.getAvailableBalance(
      targetAsset,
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

  /// Ước tính tổng giá trị USDT của lệnh (dùng cho Bán Market/Limit và Mua Limit).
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

  /// Ước tính lượng coin cơ sở nhận về khi Mua Market bằng số tiền `quoteUsdt`.
  double estimateReceivedCoin({
    required double quoteUsdt,
    required CoinMarketModel coin,
  }) {
    final unitPrice = coin.currentPrice ?? 0;
    if (unitPrice <= 0 || quoteUsdt <= 0) return 0;
    return quoteUsdt / unitPrice;
  }

  /// Đặt lệnh tổng quát cho cả 4 chế độ (`MARKET BUY`, `MARKET SELL`, `LIMIT BUY`, `LIMIT SELL`).
  ///
  /// - `MARKET BUY`: [primaryAmountText] là số tiền USDT muốn chi (`quoteOrderQty`).
  /// - Các chế độ còn lại: [primaryAmountText] là số lượng coin cơ sở (`quantity`).
  Future<bool> submitOrder({
    required CoinMarketModel coin,
    required String primaryAmountText,
    String? limitPriceText,
  }) async {
    final amount =
        double.tryParse(primaryAmountText.replaceAll(',', '.').trim());
    if (amount == null || amount <= 0) {
      final msg = (_side == TradeSide.buy && _orderType == SellOrderType.market)
          ? 'Vui lòng nhập số tiền USDT muốn mua lớn hơn 0.'
          : 'Vui lòng nhập số lượng coin lớn hơn 0.';
      setFailure(Failure.business(msg), asScreenError: false);
      return false;
    }

    double? limitPrice;
    if (_orderType == SellOrderType.limit) {
      limitPrice = double.tryParse(
        (limitPriceText ?? '').replaceAll(',', '.').trim(),
      );
      if (limitPrice == null || limitPrice <= 0) {
        final label = _side == TradeSide.buy ? 'mua' : 'bán';
        setFailure(
          Failure.business('Vui lòng nhập giá đặt $label (Limit) hợp lệ.'),
          asScreenError: false,
        );
        return false;
      }
    }

    // Kiểm tra số dư Ví Demo (nếu đã tải được số dư > 0).
    if (_availableBalance > 0) {
      if (_side == TradeSide.sell && amount > _availableBalance) {
        setFailure(
          const Failure.business('Số lượng bán vượt quá số dư khả dụng.'),
          asScreenError: false,
        );
        return false;
      }
      if (_side == TradeSide.buy) {
        final requiredUsdt = _orderType == SellOrderType.market
            ? amount
            : amount * (limitPrice ?? 0);
        if (requiredUsdt > _availableBalance) {
          setFailure(
            const Failure.business('Số tiền mua vượt quá số dư USDT khả dụng.'),
            asScreenError: false,
          );
          return false;
        }
      }
    }

    final isMarketBuy =
        _side == TradeSide.buy && _orderType == SellOrderType.market;
    final idempotencyKey = ensureIdempotencyKey();

    final ok = await runAction<TradeOrder>(
      () => _repository.placeOrder(
        baseAsset: coin.symbol,
        side: _side,
        type: _orderType,
        quoteOrderQty: isMarketBuy ? amount : null,
        quantity: isMarketBuy ? null : amount,
        limitPrice: _orderType == SellOrderType.limit ? limitPrice : null,
        idempotencyKey: idempotencyKey,
      ),
      onData: (order) => _lastOrder = order,
    );

    if (ok) {
      // Thành công -> xoá khóa đã dùng và cập nhật lại số dư Ví Demo.
      _pendingIdempotencyKey = null;
      _reconcileRequired = false;
      await loadBalance(coin.symbol);
      return true;
    }

    final err = failure;
    final isIndeterminateOrNetwork = err != null &&
        (err.isNetwork ||
            err.code == 'UPSTREAM_TIMEOUT' ||
            err.statusCode == 504);

    if (isIndeterminateOrNetwork) {
      // QUAN TRỌNG: Giữ nguyên _pendingIdempotencyKey để nếu người dùng bấm thử lại,
      // server sẽ đối chiếu lệnh cũ thay vì khớp lệnh lần thứ hai!
      _reconcileRequired =
          err.code == 'UPSTREAM_TIMEOUT' || err.statusCode == 504;
    } else {
      // Lỗi từ chối rõ ràng (400/422) -> huỷ khóa để người dùng sửa form gửi lại.
      _pendingIdempotencyKey = null;
      _reconcileRequired = false;
    }
    return false;
  }

  /// Wrapper tương thích cho luồng Bán coin.
  Future<bool> submitSell({
    required CoinMarketModel coin,
    required String quantityText,
    String? limitPriceText,
  }) {
    if (_side != TradeSide.sell) {
      _side = TradeSide.sell;
    }
    return submitOrder(
      coin: coin,
      primaryAmountText: quantityText,
      limitPriceText: limitPriceText,
    );
  }

  static String _generateUuidV4() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }
}

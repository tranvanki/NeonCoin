import '../../core/config/app_constants.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/result/result.dart';
import '../model/trade/trade_order.dart';
import '../model/trade/wallet_balance.dart';

/// Chiều giao dịch Spot trên Binance Testnet.
enum TradeSide {
  buy('BUY'),
  sell('SELL');

  const TradeSide(this.apiValue);
  final String apiValue;
}

/// Loại lệnh hỗ trợ trên Binance Spot Testnet.
enum SellOrderType {
  market('MARKET'),
  limit('LIMIT');

  const SellOrderType(this.apiValue);
  final String apiValue;
}

/// Repository giao tiếp với NeonCoin Server (`/api/v1/account/balances`, `/api/v1/orders`).
///
/// Không giữ bất kỳ Binance API key/secret nào trên thiết bị; mọi yêu cầu đều
/// xác thực bằng OIDC Bearer token qua BFF API và đính kèm `Idempotency-Key`.
class TradeRepository {
  TradeRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `GET /api/v1/account/balances` — đọc toàn bộ số dư Ví Demo trên Binance Testnet.
  Future<Result<WalletSnapshot>> getBalances({
    ApiCancelToken? cancelToken,
  }) =>
      _api.get<WalletSnapshot>(
        ApiEndpoints.bffBalances,
        cancelToken: cancelToken,
        parser: Parsers.objectOf(WalletSnapshot.fromJson),
      );

  /// Đọc nhanh số dư khả dụng (`free`) của 1 đồng tài sản (VD: `'USDT'`, `'BTC'`).
  Future<Result<double>> getAvailableBalance(
    String asset, {
    ApiCancelToken? cancelToken,
  }) async {
    final result = await getBalances(cancelToken: cancelToken);
    return result.map((snapshot) => snapshot.freeOf(asset));
  }

  /// `POST /api/v1/orders` — gửi lệnh Mua/Bán Market hoặc Limit tới Binance Spot Testnet.
  ///
  /// Bắt buộc truyền [idempotencyKey] trong header `Idempotency-Key` để chống khớp lệnh kép.
  Future<Result<TradeOrder>> placeOrder({
    required String baseAsset,
    String quoteAsset = 'USDT',
    required TradeSide side,
    required SellOrderType type,
    double? quoteOrderQty,
    double? quantity,
    double? limitPrice,
    required String idempotencyKey,
    ApiCancelToken? cancelToken,
  }) {
    final symbol = '${baseAsset.toUpperCase()}${quoteAsset.toUpperCase()}';
    final body = <String, dynamic>{
      'symbol': symbol,
      'side': side.apiValue,
      'type': type.apiValue,
      if (quoteOrderQty != null) 'quoteOrderQty': _formatDecimal(quoteOrderQty),
      if (quantity != null) 'quantity': _formatDecimal(quantity),
      if (type == SellOrderType.limit && limitPrice != null)
        'price': _formatDecimal(limitPrice),
    };

    return _api.post<TradeOrder>(
      ApiEndpoints.bffOrders,
      body: body,
      headers: <String, String>{
        AppConstants.headerIdempotencyKey: idempotencyKey,
      },
      cancelToken: cancelToken,
      parser: (json) {
        if (json is Map<String, dynamic>) {
          final inner = json['order'];
          if (inner is Map<String, dynamic>) {
            return TradeOrder.fromJson(inner);
          }
          return TradeOrder.fromJson(json);
        }
        return TradeOrder.fromJson(const <String, dynamic>{});
      },
    );
  }

  /// `GET /api/v1/orders` — danh sách lịch sử lệnh của người dùng hiện tại.
  Future<Result<List<TradeOrder>>> getOrders({
    int limit = 30,
    int offset = 0,
    String? symbol,
    ApiCancelToken? cancelToken,
  }) =>
      _api.get<List<TradeOrder>>(
        ApiEndpoints.bffOrders,
        query: <String, dynamic>{
          'limit': limit,
          'offset': offset,
          if (symbol != null && symbol.isNotEmpty)
            'symbol': symbol.toUpperCase(),
        },
        cancelToken: cancelToken,
        parser: (json) {
          if (json is Map<String, dynamic>) {
            final list = json['orders'];
            if (list is List) {
              return list
                  .whereType<Map<String, dynamic>>()
                  .map(TradeOrder.fromJson)
                  .toList(growable: false);
            }
          }
          return const <TradeOrder>[];
        },
      );

  /// `GET /api/v1/orders/:id` — đọc chi tiết 1 lệnh và kích hoạt đối chiếu với Binance Testnet.
  Future<Result<TradeOrder>> getOrderById(
    String orderId, {
    ApiCancelToken? cancelToken,
  }) =>
      _api.get<TradeOrder>(
        ApiEndpoints.bffOrderDetail(orderId),
        cancelToken: cancelToken,
        parser: (json) {
          if (json is Map<String, dynamic>) {
            final inner = json['order'];
            if (inner is Map<String, dynamic>) {
              return TradeOrder.fromJson(inner);
            }
            return TradeOrder.fromJson(json);
          }
          return TradeOrder.fromJson(const <String, dynamic>{});
        },
      );

  String _formatDecimal(double value) =>
      value.toStringAsFixed(8).replaceFirst(RegExp(r'\.?0+$'), '');
}

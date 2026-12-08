import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/binance_api_client.dart';
import '../../core/result/result.dart';
import '../model/trade/sell_order_result.dart';

/// Loại lệnh bán hỗ trợ trên Binance Spot.
enum SellOrderType {
  /// Bán ngay theo giá khớp tốt nhất trên thị trường.
  market('MARKET'),

  /// Đặt giá bán mong muốn; lệnh chờ khớp khi giá chạm tới mức đó.
  limit('LIMIT');

  const SellOrderType(this.apiValue);
  final String apiValue;
}

/// Repository xử lý nghiệp vụ đọc số dư ví và gửi lệnh bán lên Binance.
class BinanceTradeRepository {
  BinanceTradeRepository({required BinanceApiClient client}) : _client = client;

  final BinanceApiClient _client;

  /// Đọc số dư khả dụng (`free`) của 1 đồng coin từ `GET /api/v3/account`.
  /// [asset] ví dụ: `'BTC'`, `'ETH'`, `'BNB'`.
  Future<Result<double>> getAvailableBalance(
    String asset, {
    ApiCancelToken? cancelToken,
  }) {
    final target = asset.toUpperCase();
    return _client.signedGet<double>(
      ApiEndpoints.binanceAccount,
      cancelToken: cancelToken,
      parser: (json) {
        if (json is! Map) return 0;
        final balances = json['balances'];
        if (balances is! List) return 0;
        for (final item in balances.whereType<Map>()) {
          if (item['asset']?.toString().toUpperCase() == target) {
            return double.tryParse(item['free']?.toString() ?? '') ?? 0;
          }
        }
        return 0;
      },
    );
  }

  /// Đặt lệnh bán coin sang cặp USDT (VD: `BTCUSDT`) qua `POST /api/v3/order`.
  /// Bật [isTestOrder] = true để gọi `/api/v3/order/test` (kiểm tra hợp lệ, không khớp thật).
  Future<Result<SellOrderResult>> sellCoin({
    required String baseAsset,
    required double quantity,
    required SellOrderType type,
    String quoteAsset = 'USDT',
    double? limitPrice,
    bool isTestOrder = false,
    ApiCancelToken? cancelToken,
  }) {
    // Ghép cặp giao dịch chuẩn Binance: 'btc' + 'USDT' -> 'BTCUSDT'.
    final symbol = '${baseAsset.toUpperCase()}${quoteAsset.toUpperCase()}';

    final params = <String, String>{
      'symbol': symbol,
      'side': 'SELL',
      'type': type.apiValue,
      // Chuyển số thập phân sạch (bỏ số 0 thừa ở cuối, tránh dạng 1e-5 gây lỗi Binance).
      'quantity': _formatDecimal(quantity),
    };

    // Lệnh LIMIT bắt buộc có giá đặt (`price`) và hiệu lực (`timeInForce: GTC`).
    if (type == SellOrderType.limit && limitPrice != null) {
      params['price'] = _formatDecimal(limitPrice);
      params['timeInForce'] =
          'GTC'; // Good-Til-Canceled: treo đến khi khớp hoặc hủy
    }

    final endpoint =
        isTestOrder ? ApiEndpoints.binanceOrderTest : ApiEndpoints.binanceOrder;

    return _client.signedPost<SellOrderResult>(
      endpoint,
      params: params,
      cancelToken: cancelToken,
      parser: Parsers.objectOf(SellOrderResult.fromJson),
    );
  }

  /// Định dạng số lượng/giá thành chuỗi thập phân tối đa 8 chữ số, xóa số 0 dư ở đuôi.
  String _formatDecimal(double value) =>
      value.toStringAsFixed(8).replaceFirst(RegExp(r'\.?0+$'), '');
}

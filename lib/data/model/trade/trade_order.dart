import '../../../core/utils/json_x.dart';

/// Bản ghi lệnh giao dịch đồng bộ từ NeonCoin Server (`/api/v1/orders`).
class TradeOrder {
  const TradeOrder({
    required this.id,
    required this.clientOrderId,
    this.exchangeOrderId,
    required this.symbol,
    required this.side,
    required this.type,
    required this.status,
    this.quoteOrderQty,
    this.quantity,
    this.price,
    required this.executedQty,
    required this.cummulativeQuoteQty,
    this.errorCode,
    this.errorMessage,
    this.lastReconciledAt,
    this.createdAt,
    this.updatedAt,
  });

  factory TradeOrder.fromJson(Map<String, dynamic> json) {
    final rawExId = json.pick(['exchangeOrderId', 'orderId']);
    return TradeOrder(
      id: json.str(['id']),
      clientOrderId: json.str(['clientOrderId']),
      exchangeOrderId: switch (rawExId) {
        final int v => v,
        final num v => v.toInt(),
        final String s => int.tryParse(s),
        _ => null,
      },
      symbol: json.str(['symbol']),
      side: json.str(['side'], fallback: 'BUY').toUpperCase(),
      type: json.str(['type'], fallback: 'MARKET').toUpperCase(),
      status: json.str(['status'], fallback: 'UNKNOWN').toUpperCase(),
      quoteOrderQty: json.pick(['quoteOrderQty']) != null
          ? json.dbl(['quoteOrderQty'])
          : null,
      quantity: json.pick(['quantity']) != null ? json.dbl(['quantity']) : null,
      price: json.pick(['price']) != null ? json.dbl(['price']) : null,
      executedQty: json.dbl(['executedQty']),
      cummulativeQuoteQty: json.dbl(['cummulativeQuoteQty']),
      errorCode: json.strOrNull(['errorCode']),
      errorMessage: json.strOrNull(['errorMessage']),
      lastReconciledAt: json.date(['lastReconciledAt']),
      createdAt: json.date(['createdAt']),
      updatedAt: json.date(['updatedAt']),
    );
  }

  final String id;
  final String clientOrderId;
  final int? exchangeOrderId;
  final String symbol;
  final String side;
  final String type;
  final String status;
  final double? quoteOrderQty;
  final double? quantity;
  final double? price;
  final double executedQty;
  final double cummulativeQuoteQty;
  final String? errorCode;
  final String? errorMessage;
  final DateTime? lastReconciledAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Lệnh bị timeout mạng chưa rõ kết quả trên Binance Testnet — bắt buộc đối chiếu trước khi retry.
  bool get isIndeterminate => status == 'UNKNOWN';

  /// Lệnh còn đang mở trên sổ lệnh Testnet.
  bool get isOpen => status == 'NEW' || status == 'PARTIALLY_FILLED';

  /// Đối chiếu xác nhận lệnh chưa từng lên sàn (-2013) hoặc đã bị từ chối -> an toàn để tạo lệnh mới.
  bool get canRetrySafely =>
      status == 'EXPIRED_UNSENT' || status == 'REJECTED';
}

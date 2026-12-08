class SellOrderResult {
  SellOrderResult({
    required this.orderId,
    required this.symbol,
    required this.status,
    required this.type,
    required this.side,
    required this.executedQty,
    required this.cummulativeQuoteQty,
  });
  final int orderId; // Mã lệnh trên Binance
  final String symbol; // Cặp giao dịch (VD: BTCUSDT)
  final String status; // Trạng thái: FILLED (đã khớp), NEW (đang treo)...
  final String type; // Loại lệnh: MARKET hoặc LIMIT
  final String side; // Chiều lệnh: SELL
  final double executedQty; // Số lượng coin đã bán khớp
  final double cummulativeQuoteQty; // Tổng USDT thực nhận được
  ///Map JSON từ Binance trả về thành đối tượng Dart an toàn kiểu dữ liệu.
  factory SellOrderResult.fromJson(Map<String, dynamic> json) {
    return SellOrderResult(
      orderId: (json['orderId'] as num?)?.toInt() ?? 0,
      symbol: json['symbol']?.toString() ?? '',
      status: json['status']?.toString() ?? 'UNKNOWN',
      type: json['type']?.toString() ?? '',
      side: json['side']?.toString() ?? 'SELL',
      executedQty: double.tryParse(json['executedQty']?.toString() ?? '') ?? 0,
      cummulativeQuoteQty:
          double.tryParse(json['cummulativeQuoteQty']?.toString() ?? '') ?? 0,
    );
  }
}

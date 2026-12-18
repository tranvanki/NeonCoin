import 'dart:convert';

class BinanceTicker {
  const BinanceTicker({
    required this.symbol,
    required this.lastPrice,
    required this.priceChangePercent,
  });

  final String symbol;
  final double lastPrice;
  final double priceChangePercent;

  static BinanceTicker? tryParse(Object? message) {
    if (message is! String) return null;

    Object? decoded;
    try {
      decoded = jsonDecode(message);
    } on FormatException {
      return null;
    }

    if (decoded is! Map) return null;
    final data = decoded['data'];
    if (data is! Map) return null;

    final symbol = data['s']?.toString();
    final lastPrice = double.tryParse(data['c']?.toString() ?? '');
    final priceChangePercent = double.tryParse(data['P']?.toString() ?? '');
    if (symbol == null ||
        lastPrice == null ||
        !lastPrice.isFinite ||
        lastPrice <= 0 ||
        priceChangePercent == null ||
        !priceChangePercent.isFinite) {
      return null;
    }

    return BinanceTicker(
      symbol: symbol,
      lastPrice: lastPrice,
      priceChangePercent: priceChangePercent,
    );
  }
}

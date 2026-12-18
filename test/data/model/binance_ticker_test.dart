import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hhmmobile/data/model/crypto/binance_ticker.dart';

void main() {
  test('parses Binance combined ticker messages', () {
    final ticker = BinanceTicker.tryParse(
      jsonEncode({
        'stream': 'btcusdt@ticker',
        'data': {
          's': 'BTCUSDT',
          'c': '67234.50',
          'P': '1.25',
        },
      }),
    );

    expect(ticker?.symbol, 'BTCUSDT');
    expect(ticker?.lastPrice, 67234.5);
    expect(ticker?.priceChangePercent, 1.25);
  });

  test('ignores malformed or incomplete ticker messages', () {
    expect(BinanceTicker.tryParse('not json'), isNull);
    expect(
      BinanceTicker.tryParse(jsonEncode({
        'data': {'s': 'BTCUSDT'}
      })),
      isNull,
    );
  });
}

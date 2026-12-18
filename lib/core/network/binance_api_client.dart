import 'package:dio/dio.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../error/error_mapper.dart';
import '../result/result.dart';
import '../../data/model/crypto/binance_ticker.dart';
import 'api_client.dart';
import 'api_endpoints.dart';

/// Client chỉ đọc metadata và giá giao dịch công khai từ Binance.
///
/// Tuyệt đối KHÔNG chứa API key/secret, KHÔNG ký lệnh và KHÔNG gọi bất kỳ
/// endpoint giao dịch hay số dư nào. Mọi thao tác ví & đặt lệnh đều đi qua NeonCoin Server.
class BinanceApiClient {
  BinanceApiClient({Dio? publicMarketDio})
      : _publicMarketDio = publicMarketDio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://data-api.binance.vision',
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 15),
                responseType: ResponseType.json,
              ),
            );

  final Dio _publicMarketDio;

  BinanceTickerSession connectUsdtTickers(Set<String> symbols) {
    if (symbols.isEmpty) {
      throw ArgumentError.value(symbols, 'symbols', 'Must not be empty.');
    }

    final streamNames = symbols
        .map((symbol) => '${symbol.toLowerCase()}@ticker')
        .toList()
      ..sort();
    final uri = Uri.parse(
      'wss://stream.binance.com:9443/stream?streams=${streamNames.join('/')}',
    );
    return BinanceTickerSession(WebSocketChannel.connect(uri));
  }

  /// Lấy tập hợp mã coin (VD: {'BTC', 'ETH', 'BNB', 'SOL'...}) đang niêm yết
  /// cặp USDT để lọc bỏ coin rác trong ô tìm kiếm CoinGecko.
  Future<Result<Set<String>>> getTradableUsdtSymbols({
    ApiCancelToken? cancelToken,
  }) async {
    try {
      final response = await _publicMarketDio.get<dynamic>(
        ApiEndpoints.binanceExchangeInfo,
        queryParameters: const {'permissions': 'SPOT'},
        cancelToken: cancelToken,
      );
      final data = response.data;
      if (data is! Map) return const Ok(<String>{});
      final symbols = data['symbols'];
      if (symbols is! List) return const Ok(<String>{});

      final leveragedSuffix = RegExp(r'(UP|DOWN|BULL|BEAR)$');
      final result = <String>{};
      for (final raw in symbols.whereType<Map>()) {
        final status = raw['status']?.toString();
        final quote = raw['quoteAsset']?.toString().toUpperCase();
        final base = raw['baseAsset']?.toString().toUpperCase() ?? '';
        if (status == 'TRADING' &&
            quote == 'USDT' &&
            base.isNotEmpty &&
            !leveragedSuffix.hasMatch(base)) {
          result.add(base);
        }
      }
      return Ok(result);
    } catch (e, s) {
      return Err(ErrorMapper.map(e, s));
    }
  }
}

class BinanceTickerSession {
  BinanceTickerSession(this._channel);

  final WebSocketChannel _channel;
  Future<void> get ready => _channel.ready;

  Stream<BinanceTicker> get tickers => _channel.stream
      .map(BinanceTicker.tryParse)
      .where((ticker) => ticker != null)
      .cast<BinanceTicker>();

  Future<void> close() => _channel.sink.close();
}

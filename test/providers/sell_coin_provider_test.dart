import 'package:flutter_test/flutter_test.dart';
import 'package:hhmmobile/core/error/failure.dart';
import 'package:hhmmobile/core/network/api_client.dart';
import 'package:hhmmobile/core/result/result.dart';
import 'package:hhmmobile/data/model/trade/trade_order.dart';
import 'package:hhmmobile/data/repository/trade_repository.dart';
import 'package:hhmmobile/providers/sell_coin_provider.dart';

import '../support/fake_market_repository.dart';

class _RecordingTradeRepository extends Fake implements TradeRepository {
  final List<Map<String, Object?>> calls = [];
  Result<TradeOrder> nextOrderResult = const Ok(
    TradeOrder(
      id: 'ord-1',
      clientOrderId: 'nc_123',
      exchangeOrderId: 9911,
      symbol: 'BTCUSDT',
      side: 'BUY',
      type: 'MARKET',
      status: 'FILLED',
      executedQty: 0.001,
      cummulativeQuoteQty: 50,
    ),
  );

  @override
  Future<Result<double>> getAvailableBalance(
    String asset, {
    ApiCancelToken? cancelToken,
  }) async =>
      Ok(asset == 'USDT' ? 5000.0 : 2.5);

  @override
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
  }) async {
    calls.add({
      'baseAsset': baseAsset,
      'side': side,
      'type': type,
      'quoteOrderQty': quoteOrderQty,
      'quantity': quantity,
      'limitPrice': limitPrice,
      'idempotencyKey': idempotencyKey,
    });
    return nextOrderResult;
  }
}

void main() {
  group('SellCoinProvider (4 order modes & Idempotency-Key lifecycle)', () {
    late _RecordingTradeRepository repo;
    late SellCoinProvider provider;
    final btc = coin('bitcoin', rank: 1, price: 50000.0);

    setUp(() {
      repo = _RecordingTradeRepository();
      provider = SellCoinProvider(repository: repo);
      addTearDown(provider.dispose);
    });

    test('sends quoteOrderQty for MARKET BUY, quantity for SELL, and quantity+price for LIMIT',
        () async {
      // 1. MARKET BUY -> quoteOrderQty
      provider.setSide(TradeSide.buy);
      provider.setOrderType(SellOrderType.market);
      expect(
        await provider.submitOrder(coin: btc, primaryAmountText: '100'),
        isTrue,
      );
      expect(repo.calls.last['side'], TradeSide.buy);
      expect(repo.calls.last['type'], SellOrderType.market);
      expect(repo.calls.last['quoteOrderQty'], 100.0);
      expect(repo.calls.last['quantity'], isNull);
      expect(repo.calls.last['limitPrice'], isNull);

      // 2. MARKET SELL -> quantity
      provider.setSide(TradeSide.sell);
      provider.setOrderType(SellOrderType.market);
      expect(
        await provider.submitOrder(coin: btc, primaryAmountText: '0.25'),
        isTrue,
      );
      expect(repo.calls.last['side'], TradeSide.sell);
      expect(repo.calls.last['quoteOrderQty'], isNull);
      expect(repo.calls.last['quantity'], 0.25);
      expect(repo.calls.last['limitPrice'], isNull);

      // 3. LIMIT BUY -> quantity + limitPrice
      provider.setSide(TradeSide.buy);
      provider.setOrderType(SellOrderType.limit);
      expect(
        await provider.submitOrder(
          coin: btc,
          primaryAmountText: '0.1',
          limitPriceText: '48000',
        ),
        isTrue,
      );
      expect(repo.calls.last['side'], TradeSide.buy);
      expect(repo.calls.last['type'], SellOrderType.limit);
      expect(repo.calls.last['quoteOrderQty'], isNull);
      expect(repo.calls.last['quantity'], 0.1);
      expect(repo.calls.last['limitPrice'], 48000.0);
    });

    test(
        'preserves exact Idempotency-Key across retry after 504 UPSTREAM_TIMEOUT and rotates after success',
        () async {
      provider.setSide(TradeSide.buy);
      repo.nextOrderResult = const Err(
        Failure(
          kind: FailureKind.server,
          message: 'Timeout waiting for Binance Testnet',
          code: 'UPSTREAM_TIMEOUT',
          statusCode: 504,
        ),
      );

      final firstAttempt =
          await provider.submitOrder(coin: btc, primaryAmountText: '50');
      expect(firstAttempt, isFalse);
      expect(provider.reconcileRequired, isTrue);
      final firstKey = repo.calls.single['idempotencyKey'] as String;
      expect(firstKey.length, greaterThanOrEqualTo(32));

      // Retrying without changing parameters MUST reuse the exact same Idempotency-Key!
      repo.nextOrderResult = const Ok(
        TradeOrder(
          id: 'ord-reconciled',
          clientOrderId: 'nc_abc',
          exchangeOrderId: 9912,
          symbol: 'BTCUSDT',
          side: 'BUY',
          type: 'MARKET',
          status: 'FILLED',
          executedQty: 0.001,
          cummulativeQuoteQty: 50,
        ),
      );
      final secondAttempt =
          await provider.submitOrder(coin: btc, primaryAmountText: '50');
      expect(secondAttempt, isTrue);
      expect(provider.reconcileRequired, isFalse);
      expect(repo.calls[1]['idempotencyKey'], equals(firstKey));

      // A subsequent brand-new order MUST generate a fresh Idempotency-Key!
      await provider.submitOrder(coin: btc, primaryAmountText: '50');
      expect(repo.calls[2]['idempotencyKey'], isNot(equals(firstKey)));
    });
  });
}

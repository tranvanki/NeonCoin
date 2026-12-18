import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hhmmobile/app/theme/app_theme.dart';
import 'package:hhmmobile/core/network/api_client.dart';
import 'package:hhmmobile/core/result/result.dart';
import 'package:hhmmobile/data/repository/trade_repository.dart';
import 'package:hhmmobile/providers/sell_coin_provider.dart';
import 'package:hhmmobile/views/screens/coin/sell_coin_screen.dart';
import 'package:provider/provider.dart';

import '../../support/fake_market_repository.dart';

class _FakeTradeRepository extends Fake implements TradeRepository {
  _FakeTradeRepository({this.coinBalance = 2.0, this.usdtBalance = 1000.0});

  double coinBalance;
  double usdtBalance;

  @override
  Future<Result<double>> getAvailableBalance(
    String asset, {
    ApiCancelToken? cancelToken,
  }) async =>
      Ok(asset.toUpperCase() == 'USDT' ? usdtBalance : coinBalance);
}

void main() {
  group('SellCoinScreen (Unified Buy & Sell Spot Testnet)', () {
    late _FakeTradeRepository tradeRepo;
    late SellCoinProvider provider;

    setUp(() {
      tradeRepo = _FakeTradeRepository(coinBalance: 2.0, usdtBalance: 1000.0);
      provider = SellCoinProvider(repository: tradeRepo);
      addTearDown(provider.dispose);
    });

    Future<void> pumpTradeScreen(
      WidgetTester tester, {
      double width = 390,
      double textScale = 1.0,
      TradeSide initialSide = TradeSide.sell,
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 844);
      addTearDown(tester.view.reset);

      final btc = coin('btc', rank: 1, price: 47829.0);

      await tester.pumpWidget(
        ChangeNotifierProvider<SellCoinProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: SellCoinScreen(coin: btc, initialSide: initialSide),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets(
        'renders Sell mode, switches to Buy Market/Limit mode, and updates summary',
        (tester) async {
      await pumpTradeScreen(tester);

      expect(find.text('BTC/USDT'), findsOneWidget);
      expect(find.text(r'$47,829.00'), findsOneWidget);
      expect(find.text('Mua'), findsOneWidget);
      expect(find.text('Bán'), findsOneWidget);
      expect(find.text('Giá thị trường (Market)'), findsOneWidget);
      expect(find.text('Đặt giá (Limit)'), findsOneWidget);
      expect(find.text('Tối đa'), findsOneWidget);
      expect(find.text('Số lượng bán'), findsOneWidget);
      expect(find.text('Giá ước tính'), findsOneWidget);
      expect(find.text('Phí giao dịch (0.1%)'), findsOneWidget);
      expect(find.text('Ước tính nhận về'), findsOneWidget);
      expect(find.text('Bán BTC'), findsOneWidget);

      final y25 = tester.getTopLeft(find.text('25%')).dy;
      final y50 = tester.getTopLeft(find.text('50%')).dy;
      final y75 = tester.getTopLeft(find.text('75%')).dy;
      final y100 = tester.getTopLeft(find.text('100%')).dy;
      expect(y25, equals(y50));
      expect(y50, equals(y75));
      expect(y75, equals(y100));

      // Tapping 50% of 2.0 BTC fills 1 BTC -> gross $47,829.00, fee $47.83, net $47,781.17.
      await tester.tap(find.text('50%'));
      await tester.pump();

      expect(find.text('1'), findsOneWidget);
      expect(find.text(r'$47.83'), findsOneWidget);
      expect(find.text(r'$47,781.17'), findsOneWidget);

      // Switching to Limit order reveals "Giá đặt bán" input card.
      await tester.tap(find.text('Đặt giá (Limit)'));
      await tester.pump();
      expect(find.text('Giá đặt bán'), findsOneWidget);

      // Switching to Buy mode loads USDT balance and shows "Giá đặt mua" & "Mua BTC".
      await tester.tap(find.text('Mua'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Giá đặt mua'), findsOneWidget);
      expect(find.text('Số lượng mua'), findsOneWidget);
      expect(find.text('Mua BTC'), findsOneWidget);

      // Switching Buy back to Market mode uses quoteOrderQty ("Số tiền mua" in USDT).
      await tester.tap(find.text('Giá thị trường (Market)'));
      await tester.pump();
      expect(find.text('Số tiền mua'), findsOneWidget);
    });

    testWidgets(
        'does not overflow on narrow 320px screen at 1.3x text scale in Sell and Buy modes',
        (tester) async {
      await pumpTradeScreen(tester, width: 320, textScale: 1.3);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Đặt giá (Limit)'));
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Mua'));
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}

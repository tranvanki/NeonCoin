import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hhmmobile/app/theme/app_theme.dart';
import 'package:hhmmobile/core/network/api_client.dart';
import 'package:hhmmobile/core/result/result.dart';
import 'package:hhmmobile/data/repository/binance_trade_repository.dart';
import 'package:hhmmobile/providers/sell_coin_provider.dart';
import 'package:hhmmobile/views/screens/coin/sell_coin_screen.dart';
import 'package:provider/provider.dart';

import '../../support/fake_market_repository.dart';

class _FakeBinanceTradeRepository extends Fake
    implements BinanceTradeRepository {
  _FakeBinanceTradeRepository({this.balance = 2.0});

  double balance;

  @override
  Future<Result<double>> getAvailableBalance(
    String asset, {
    ApiCancelToken? cancelToken,
  }) async =>
      Ok(balance);
}

void main() {
  group('SellCoinScreen', () {
    late _FakeBinanceTradeRepository tradeRepo;
    late SellCoinProvider provider;

    setUp(() {
      tradeRepo = _FakeBinanceTradeRepository(balance: 2.0);
      provider = SellCoinProvider(repository: tradeRepo);
      addTearDown(provider.dispose);
    });

    Future<void> pumpSellScreen(
      WidgetTester tester, {
      double width = 390,
      double textScale = 1.0,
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
            home: SellCoinScreen(coin: btc),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets(
        'renders header, Buy/Sell switcher, percentage pills on one row, and updates fee/net summary',
        (tester) async {
      await pumpSellScreen(tester);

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

      // Verify all 4 percentage pills align on a single horizontal row at 36px height.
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
    });

    testWidgets(
        'does not overflow on narrow 320px screen at 1.3x text scale in Market and Limit modes',
        (tester) async {
      await pumpSellScreen(tester, width: 320, textScale: 1.3);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Đặt giá (Limit)'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}

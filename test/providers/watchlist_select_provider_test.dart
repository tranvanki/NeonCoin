import 'package:flutter_test/flutter_test.dart';
import 'package:hhmmobile/core/result/result.dart';
import 'package:hhmmobile/data/model/crypto/coin_market.dart';
import 'package:hhmmobile/data/repository/coin_repository.dart';
import 'package:hhmmobile/providers/watchlist_select_provider.dart';

import '../support/fake_coin_repository.dart';
import '../support/fake_market_repository.dart';

void main() {
  group('WatchlistSelectProvider (Binance junk-coin filter)', () {
    late FakeCoinRepository coinRepo;
    late FakeMarketRepository marketRepo;
    late WatchlistSelectProvider provider;

    setUp(() {
      coinRepo = FakeCoinRepository()
        ..binanceWhitelist = {'BTC', 'ETH', 'SOL'};
      marketRepo = FakeMarketRepository();
      provider = WatchlistSelectProvider(
        coinRepo: coinRepo,
        marketRepo: marketRepo,
      );
      addTearDown(provider.dispose);
    });

    test(
        'filters out coins not in Binance Spot whitelist and deduplicates fake symbols',
        () async {
      marketRepo.marketsHandler = (page, _) => Ok([
            coinWithSymbol('bitcoin', symbol: 'btc', name: 'Bitcoin', rank: 1),
            coinWithSymbol('fake-bitcoin',
                symbol: 'btc', name: 'Fake BTC', rank: 4200),
            coinWithSymbol('junkdoge',
                symbol: 'junk', name: 'Junk Coin', rank: 120),
            coinWithSymbol('ethereum',
                symbol: 'eth', name: 'Ethereum', rank: 2),
          ]);

      await provider.init();

      expect(provider.coins.map((c) => c.id).toList(), ['bitcoin', 'ethereum']);
    });

    test(
        'ranks exact symbol match first and filters remote search through Binance whitelist',
        () async {
      coinRepo.binanceWhitelist = {'BTC', 'WBTC', 'SOL'};
      marketRepo.marketsHandler = (_, __) => Ok([
            coinWithSymbol('wrapped-bitcoin',
                symbol: 'wbtc', name: 'Wrapped Bitcoin', rank: 18),
          ]);
      coinRepo.searchHandler = (_) => const Ok([
            SelectableCoin(
              id: 'scam-btc',
              symbol: 'SBTC',
              name: 'Scam BTC',
              marketCapRank: 80,
            ),
            SelectableCoin(
              id: 'bitcoin',
              symbol: 'BTC',
              name: 'Bitcoin',
              marketCapRank: 1,
            ),
            SelectableCoin(
              id: 'fake-btc-copy',
              symbol: 'BTC',
              name: 'Fake BTC Copy',
              marketCapRank: 5000,
            ),
          ]);

      await provider.init();
      provider.setQuery('btc');
      await Future<void>.delayed(const Duration(milliseconds: 500));

      expect(
        provider.coins.map((c) => c.id).toList(),
        ['bitcoin', 'wrapped-bitcoin'],
      );
    });
  });
}

CoinMarketModel coinWithSymbol(
  String id, {
  required String symbol,
  required String name,
  required int rank,
}) =>
    CoinMarketModel(
      id: id,
      symbol: symbol,
      name: name,
      image: '',
      currentPrice: 100,
      marketCapRank: rank,
      lastUpdated: DateTime(2026),
    );

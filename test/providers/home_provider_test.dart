import 'package:flutter_test/flutter_test.dart';
import 'package:hhmmobile/providers/home_provider.dart';

import '../support/fake_market_repository.dart';

void main() {
  group('HomeProvider', () {
    test('loads only the three home coins with real sparkline data', () async {
      final repository = FakeMarketRepository();
      final provider = HomeProvider(repository: repository);
      addTearDown(provider.dispose);

      await provider.load();
      await pumpEventQueue();

      expect(repository.marketCalls.single.perPage, HomeProvider.topCount);
      expect(repository.marketCalls.single.sparkline, isTrue);
      expect(provider.global, same(emptyGlobal));
    });
  });
}

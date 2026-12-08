import 'dart:async';

import '../core/config/app_constants.dart';
import '../core/network/api_client.dart';
import '../core/utils/debouncer.dart';
import '../data/model/crypto/coin_market.dart';
import '../data/repository/coin_repository.dart';
import '../data/repository/market_repository.dart';
import 'base_view_model.dart';

class WatchlistSelectProvider extends BaseViewModel {
  WatchlistSelectProvider({
    required CoinRepository coinRepo,
    required MarketRepository marketRepo,
  })  : _coinRepo = coinRepository,
        _marketRepo = marketRepository;
  final CoinRepository _coinRepo;
  final MarketRepository _marketRepo;
}

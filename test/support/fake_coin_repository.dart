import 'package:flutter_test/flutter_test.dart';
import 'package:hhmmobile/core/network/api_client.dart';
import 'package:hhmmobile/core/result/result.dart';
import 'package:hhmmobile/data/model/crypto/token_model.dart';
import 'package:hhmmobile/data/repository/coin_repository.dart';

/// Repository giả cho test provider: trả danh sách token đã cấu hình, đếm số
/// lần gọi để kiểm tra cache/tải lại.
class FakeCoinRepository extends Fake implements CoinRepository {
  Result<List<TokenModel>> tokensResult = const Ok(<TokenModel>[]);
  Set<String> binanceWhitelist = const <String>{};
  Result<List<SelectableCoin>> Function(String keyword) searchHandler =
      (_) => const Ok(<SelectableCoin>[]);
  int getTokensCalls = 0;

  @override
  Future<Result<List<TokenModel>>> getTokens({
    bool includePlatforms = true,
    ApiCancelToken? cancelToken,
    bool forceRefresh = false,
  }) async {
    getTokensCalls++;
    return tokensResult;
  }

  @override
  Future<Set<String>> getBinanceWhitelist({ApiCancelToken? cancelToken}) async =>
      binanceWhitelist;

  @override
  Future<Result<List<SelectableCoin>>> searchCoins(
    String keyword, {
    ApiCancelToken? cancelToken,
  }) async =>
      searchHandler(keyword);
}

TokenModel token(String id, {String? symbol, String? name}) => TokenModel(
      id: id,
      symbol: symbol ?? id,
      name: name ?? id,
      platforms: const {},
    );

import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/result/result.dart';

/// Repository đồng bộ danh sách coin theo dõi của tài khoản qua NeonCoin Server.
///
/// Server chỉ giữ mảng CoinGecko `coinId` trong PostgreSQL theo từng `user_id`;
/// giá và biến động 24h vẫn do app gọi trực tiếp từ CoinGecko API.
class WatchlistRepository {
  const WatchlistRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `GET /api/v1/watchlist` — đọc danh sách `coinIds` của người dùng hiện tại.
  Future<Result<List<String>>> getWatchlistIds({
    ApiCancelToken? cancelToken,
  }) =>
      _api.get<List<String>>(
        ApiEndpoints.bffWatchlist,
        cancelToken: cancelToken,
        parser: (json) {
          if (json is! Map) return const <String>[];
          final raw = json['coinIds'];
          if (raw is! List) return const <String>[];
          return raw
              .map((e) => e?.toString().trim().toLowerCase() ?? '')
              .where((id) => id.isNotEmpty)
              .toList(growable: false);
        },
      );

  /// `PUT /api/v1/watchlist/:coinId` — thêm idempotent 1 coin lên PostgreSQL.
  Future<Result<Unit>> addCoin(
    String coinId, {
    ApiCancelToken? cancelToken,
  }) =>
      _api.put<Unit>(
        ApiEndpoints.bffWatchlistCoin(coinId.trim().toLowerCase()),
        cancelToken: cancelToken,
        parser: Parsers.unitParser,
      );

  /// `DELETE /api/v1/watchlist/:coinId` — xoá 1 coin khỏi watchlist trên PostgreSQL.
  Future<Result<Unit>> removeCoin(
    String coinId, {
    ApiCancelToken? cancelToken,
  }) =>
      _api.delete<Unit>(
        ApiEndpoints.bffWatchlistCoin(coinId.trim().toLowerCase()),
        cancelToken: cancelToken,
        parser: Parsers.unitParser,
      );
}

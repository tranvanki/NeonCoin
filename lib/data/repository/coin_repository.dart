import 'package:hhmmobile/core/network/binance_api_client.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/result/result.dart';
import '../model/crypto/coin_market.dart';
import '../model/crypto/token_model.dart';

/// Model gọn cho màn chọn Watchlist & Search (có đủ CoinGecko ID, logo và hạng vốn hóa).
class SelectableCoin {
  const SelectableCoin({
    required this.id,
    required this.symbol,
    required this.name,
    this.imageUrl,
    this.marketCapRank,
  });

  final String id; // CoinGecko ID (VD: 'bitcoin') để lưu vào Watchlist
  final String symbol; // Mã giao dịch in hoa (VD: 'BTC') khớp với Binance
  final String name; // Tên đầy đủ (VD: 'Bitcoin')
  final String? imageUrl; // Ảnh logo từ CoinGecko
  final int?
      marketCapRank; // Thứ hạng vốn hóa (#1, #2...) để xếp coin chuẩn lên đầu

  factory SelectableCoin.fromMarket(CoinMarketModel m) => SelectableCoin(
        id: m.id,
        symbol: m.symbol.toUpperCase(),
        name: m.name,
        imageUrl: m.image,
        marketCapRank: m.marketCapRank,
      );

  factory SelectableCoin.fromSearchJson(Map<String, dynamic> json) =>
      SelectableCoin(
        id: json['id']?.toString() ?? '',
        symbol: (json['symbol']?.toString() ?? '').toUpperCase(),
        name: json['name']?.toString() ?? '',
        imageUrl: json['large']?.toString() ?? json['thumb']?.toString(),
        marketCapRank: (json['market_cap_rank'] as num?)?.toInt(),
      );
}

/// Nguồn dữ liệu token từ CoinGecko.
class CoinRepository {
  CoinRepository(
      {required ApiClient apiClient, required BinanceApiClient binance})
      : _api = apiClient,
        _binance = binance;

  final ApiClient _api;
  final BinanceApiClient _binance;
  // Vùng nhớ tạm lưu Cache tại Repository (tồn tại suốt vòng đời app)
  List<TokenModel>? _cachedTokens;
  DateTime? _cachedAt;

  /// Khoảng tối thiểu giữa hai lần gọi mạng cho danh sách token.
  ///
  /// `/coins/list` không có phân trang hay delta API nên mỗi lần gọi thật tải
  /// lại toàn bộ ~22k token; chặn refresh dồn dập để không đốt rate limit 429.
  static const Duration _minRefetch = Duration(seconds: 60);
  // Cache RAM tập mã coin Binance Spot suốt phiên chạy app.
  Set<String>? _cachedBinanceSymbols;

  /// `GET /coins/list` — toàn bộ token CoinGecko đang theo dõi.
  ///
  /// Endpoint trả một mảng phẳng (không phân trang), mỗi phần tử là
  /// `TokenModel`. Parser chạy trong [ApiClient] nên lỗi parse được đổi
  /// thành [Failure] thay vì ném ra ngoài.
  Future<Result<List<TokenModel>>> getTokens(
      {bool includePlatforms = true,
      ApiCancelToken? cancelToken,
      bool forceRefresh = false}) async {
    final cached = _cachedTokens;
    if (cached != null && cached.isNotEmpty) {
      final fetchedAt = _cachedAt;
      final stillFresh = fetchedAt != null &&
          DateTime.now().difference(fetchedAt) < _minRefetch;
      // Có cache: trả cache luôn, trừ khi refresh và cache đã quá cũ.
      if (!forceRefresh || stillFresh) return Ok(cached);
    }
    // Nếu CHƯA CÓ CACHE -> Gọi API lên Server để lấy dữ liệu lần đầu
    final result = await _api.get<List<TokenModel>>(
      ApiEndpoints.coinsList,
      parser: Parsers.listOf(TokenModel.fromJson),
      query: {'include_platform': includePlatforms},
      cancelToken: cancelToken,
    );
    // Lưu vào cache nếu API chạy thành công
    if (result.isOk && result.dataOrNull != null) {
      _cachedTokens = result.dataOrNull;
      _cachedAt = DateTime.now();
    }
    return result;
  }

  //coinMarkets - | **Bảng giá thị trường** | `GET /coins/markets`
  // Lấy danh sách Top coin theo vốn hóa, giá thực, biến động 24h
  // Sửa kiểu trả về từ Result<CoinMarketModel> thành Result<List<CoinMarketModel>>
  Future<Result<List<CoinMarketModel>>> getCoin({
    String vsCurrency = 'usd',
    int page = 1,
    int perPage = 100,
    bool sparkline = false,
    ApiCancelToken? cancelToken,
  }) async {
    // Khai báo rõ generic <List<CoinMarketModel>> giống hàm getTokens bên trên
    final ok = await _api.get<List<CoinMarketModel>>(
      ApiEndpoints.coinMarkets,
      parser: Parsers.listOf(CoinMarketModel.fromJson),
      query: {
        'vs_currency': vsCurrency,
        'order': 'market_cap_desc',
        'per_page': perPage,
        'page': page,
        'sparkline': sparkline, // Dùng biến truyền vào thay vì hardcode false
        'price_change_percentage': '24h',
      },
      cancelToken: cancelToken,
    );
    return ok;
  }

//searchSugesttion cho search function
  /// Gợi ý từ khoá khi gõ ở ô tìm kiếm. [cancelToken] để huỷ request cũ
  /// khi người dùng gõ tiếp.
  Future<Result<List<String>>> getSearchSuggestions(
    String keyword, {
    ApiCancelToken? cancelToken,
  }) =>
      _api.get(
        ApiEndpoints.search,
        query: {'query': keyword},
        cancelToken: cancelToken,
        parser: (json) {
          if (json is! Map) return <String>[];
          final coins = json['coins'];
          if (coins is! List) return <String>[];
          return coins
              .whereType<Map<String, dynamic>>()
              .map((coin) => coin['name']?.toString() ?? '')
              .where((name) => name.isNotEmpty)
              .toList(growable: false);
        },
      );

  /// Lấy tập symbol được niêm yết trên Binance Spot (có cache RAM).
  Future<Set<String>> getBinanceWhitelist({ApiCancelToken? cancelToken}) async {
    final cached = _cachedBinanceSymbols;
    if (cached != null && cached.isNotEmpty) return cached;

    final result = await _binance.getTradableUsdtSymbols(
      cancelToken: cancelToken,
    );
    final symbols = result.dataOrNull;
    if (symbols != null && symbols.isNotEmpty) {
      _cachedBinanceSymbols = symbols;
      return symbols;
    }
    return const <String>{};
  }

  /// Tìm coin qua `GET /search?query=...` trả đủ ID, logo và hạng vốn hóa.
  Future<Result<List<SelectableCoin>>> searchCoins(
    String keyword, {
    ApiCancelToken? cancelToken,
  }) =>
      _api.get<List<SelectableCoin>>(
        ApiEndpoints.search,
        query: {'query': keyword},
        cancelToken: cancelToken,
        parser: (json) {
          if (json is! Map) return const <SelectableCoin>[];
          final coins = json['coins'];
          if (coins is! List) return const <SelectableCoin>[];
          return coins
              .whereType<Map<String, dynamic>>()
              .map(SelectableCoin.fromSearchJson)
              .where((c) => c.id.isNotEmpty && c.symbol.isNotEmpty)
              .toList(growable: false);
        },
      );

  /// Kiểm tra một coin có vượt qua bộ lọc rác Binance Spot hay không.
  static bool passesBinanceJunkFilter(
    String upperSymbol,
    int? rank,
    Set<String> binanceSymbols,
  ) {
    if (binanceSymbols.isNotEmpty) {
      return binanceSymbols.contains(upperSymbol) && rank != null && rank > 0;
    }
    // Fallback an toàn nếu mạng chặn domain Binance: chỉ giữ Top 500 theo vốn hóa.
    return rank != null && rank > 0 && rank <= 500;
  }

  /// Lọc rác qua Binance whitelist, khử trùng mã giả mạo (giữ coin có rank tốt nhất)
  /// và chấm điểm độ khớp từ khóa.
  static List<SelectableCoin> rankAndFilterCoins({
    required Iterable<SelectableCoin> source,
    required String keyword,
    required Set<String> binanceSymbols,
  }) {
    final q = keyword.trim().toLowerCase();
    final bestBySymbol = <String, SelectableCoin>{};

    for (final c in source) {
      final upperSym = c.symbol.toUpperCase();
      if (!passesBinanceJunkFilter(upperSym, c.marketCapRank, binanceSymbols)) {
        continue;
      }

      if (q.isNotEmpty) {
        final matches = upperSym.toLowerCase().contains(q) ||
            c.name.toLowerCase().contains(q) ||
            c.id.toLowerCase().contains(q);
        if (!matches) continue;
      }

      final existing = bestBySymbol[upperSym];
      if (existing == null ||
          (c.marketCapRank ?? 999999) < (existing.marketCapRank ?? 999999)) {
        bestBySymbol[upperSym] = c;
      }
    }

    final list = bestBySymbol.values.toList();
    list.sort((a, b) {
      if (q.isNotEmpty) {
        final scoreCmp = _matchScore(a, q).compareTo(_matchScore(b, q));
        if (scoreCmp != 0) return scoreCmp;
      }
      return (a.marketCapRank ?? 999999).compareTo(b.marketCapRank ?? 999999);
    });
    return list;
  }

  static int _matchScore(SelectableCoin c, String q) {
    final sym = c.symbol.toLowerCase();
    final name = c.name.toLowerCase();
    if (sym == q) return 0;
    if (sym.startsWith(q)) return 1;
    if (name.startsWith(q)) return 2;
    return 3;
  }
}

/// Bản đồ đường dẫn API toàn ứng dụng (CoinGecko công khai & NeonCoin BFF).
/// Đây là NƠI DUY NHẤT chứa path — repository không tự nối chuỗi.
class ApiEndpoints {
  const ApiEndpoints._();

  // --- CoinGecko Public REST API (gọi trực tiếp từ Flutter) --------------
  static const String coinsList = '/coins/list';
  static const String search = '/search';
  static const String coinMarkets = '/coins/markets';
  static const String global = '/global';
  static const String trending = '/search/trending';
  static const String simplePrice = '/simple/price';
  static const String coinCategories = '/coins/categories';

  static String coinDetail(String coinId) => '/coins/$coinId';
  static String marketChart(String coinId) => '/coins/$coinId/market_chart';

  // --- Metadata Spot công khai chỉ đọc để lọc coin rác (không API key) ---
  static const String binanceExchangeInfo = '/api/v3/exchangeInfo';

  // --- NeonCoin Server REST API (/api/v1/* yêu cầu Bearer Access Token) --
  static const String bffHealth = '/health';
  static const String bffMe = '/api/v1/me';
  static const String bffWatchlist = '/api/v1/watchlist';
  static String bffWatchlistCoin(String coinId) =>
      '/api/v1/watchlist/${Uri.encodeComponent(coinId)}';
  static const String bffBalances = '/api/v1/account/balances';
  static const String bffOrders = '/api/v1/orders';
  static String bffOrderDetail(String orderId) =>
      '/api/v1/orders/${Uri.encodeComponent(orderId)}';
}

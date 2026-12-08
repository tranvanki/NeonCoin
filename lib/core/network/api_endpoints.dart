/// Bản đồ đường dẫn API CoinGecko. Đây là NƠI DUY NHẤT chứa path —
/// repository không tự nối chuỗi.
///
/// Chỉ khai báo endpoint có thật trong CoinGecko v3; app không có backend
/// riêng nên không còn nhóm `/system/*`.
class ApiEndpoints {
  const ApiEndpoints._();

  static const String coinsList = '/coins/list';
  static const String search = '/search';

  // --- Tab 1 "Tiền mã hoá" (MarketScreen) ----------------------------------
  /// Bảng xếp hạng coin; `ids=` để lọc theo danh sách (Xu thế, Theo dõi).
  static const String coinMarkets = '/coins/markets';

  /// Thẻ vốn hoá / khối lượng 24h toàn thị trường.
  static const String global = '/global';

  /// Bộ lọc "Xu thế": top coin được tìm kiếm nhiều nhất trong 24h.
  static const String trending = '/search/trending';

  // --- Tab 2 "Theo dõi" (WatchlistScreen) ----------------------------------
  // Giá danh mục dùng `coinMarkets` với `ids=`. `simplePrice` là phương án
  // nhẹ hơn khi chỉ cần giá để định giá danh mục (số lượng × giá).
  static const String simplePrice = '/simple/price';

  // --- Tab 3 "Tổng quan thị trường" (GlobalScreen) -------------------------
  /// Nhóm ngành kèm vốn hoá, biến động 24h và 3 coin đầu.
  /// "Biến động hôm nay" dùng lại `coinMarkets` + `global`.
  static const String coinCategories = '/coins/categories';

  static String coinDetail(String coinId) => '/coins/$coinId';
  static String marketChart(String coinId) => '/coins/$coinId/market_chart';
  // --- Giao dịch Binance Spot v3 -------------------------------------------
  /// Lấy giờ server Binance để tránh lỗi lệch thời gian (-1021).
  static const String binanceTime = '/api/v3/time';

  /// Lấy thông tin ví & số dư khả dụng của từng coin (cần ký HMAC).
  static const String binanceAccount = '/api/v3/account';

  /// Đặt lệnh Mua/Bán thật (cần ký HMAC).
  static const String binanceOrder = '/api/v3/order';

  /// Đặt lệnh thử — Binance kiểm tra hợp lệ nhưng không khớp lệnh thật.
  static const String binanceOrderTest = '/api/v3/order/test';

  /// Danh sách toàn bộ cặp giao dịch Spot công khai trên Binance (không cần API key).
  static const String binanceExchangeInfo = '/api/v3/exchangeInfo';
}

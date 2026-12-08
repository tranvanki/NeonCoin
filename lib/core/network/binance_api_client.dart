import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../error/error_mapper.dart';
import '../error/failure.dart';
import '../result/result.dart';
import 'api_client.dart';
import 'api_endpoints.dart';

/// Client chuyên gọi Binance Spot API v3 (ký HMAC-SHA256 & tự đồng bộ giờ server).
class BinanceApiClient {
  BinanceApiClient({required AppConfig config, Dio? dio})
      : _config = config,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: config.binanceBaseUrl,
                connectTimeout: config.apiTimeout,
                receiveTimeout: config.apiTimeout,
                sendTimeout: config.apiTimeout,
                responseType: ResponseType.json,
                // Cho phép đọc body lỗi 4xx của Binance (400/401/429) để hiển thị msg thật.
                validateStatus: (status) => status != null && status < 500,
              ),
            );

  final AppConfig _config;
  final Dio _dio;

  /// Độ lệch (ms) giữa giờ máy điện thoại và giờ server Binance.
  int? _serverTimeOffsetMs;

  /// Dio riêng đọc metadata thị trường công khai từ Binance Mainnet Data API
  /// (không cần key, luôn có đủ ~450 coin thật kể cả khi đặt lệnh đang trỏ Testnet).

  final Dio _publicMarketDio = Dio(BaseOptions(
    baseUrl: 'https://data-api.binance.vision',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    responseType: ResponseType.json,
  ));

  /// Lấy tập hợp mã coin (VD: {'BTC', 'ETH', 'BNB', 'SOL'...}) đang giao dịch
  /// cặp USDT trên Binance Spot — dùng làm bộ lọc loại bỏ coin rác.
  Future<Result<Set<String>>> getTradableUsdtSymbols({
    ApiCancelToken? cancelToken,
  }) async {
    try {
      final response = await _publicMarketDio.get<dynamic>(
        ApiEndpoints.binanceExchangeInfo,
        queryParameters: const {'permissions': 'SPOT'},
        cancelToken: cancelToken,
      );
      final data = response.data;
      if (data! is Map) return const Ok(<String>{});
      final symbols = data['symbols'];
      if (symbols is! List) return const Ok(<String>{});
      // Loại bỏ token đòn bẩy (UP/DOWN/BULL/BEAR) để danh sách sạch hoàn toàn.
      final leveragedSuffix = RegExp(r'(UP|DOWN|BULL|BEAR)$');
      final result = <String>{};
      for (final raw in symbols.whereType<Map>()) {
        final status = raw['status']?.toString();
        final quote = raw['quoteAsset']?.toString().toUpperCase();
        final base = raw['baseAsset']?.toString().toUpperCase() ?? '';
        if (status == 'TRADING' &&
            quote == 'USDT' &&
            base.isNotEmpty &&
            !leveragedSuffix.hasMatch(base)) {
          result.add(base);
        }
      }
      return Ok(result);
    } catch (e, s) {
      return Err(ErrorMapper.map(e, s));
    }
  }

  /// Gọi GET có ký chữ ký (dùng cho `/api/v3/account`).
  Future<Result<T>> signedGet<T>(
    String path, {
    required JsonParser<T> parser,
    Map<String, String> params = const {},
    ApiCancelToken? cancelToken,
  }) =>
      _sendSigned(
        method: 'GET',
        path: path,
        params: params,
        parser: parser,
        cancelToken: cancelToken,
      );

  /// Gọi POST có ký chữ ký (dùng cho `/api/v3/order`).
  Future<Result<T>> signedPost<T>(
    String path, {
    required JsonParser<T> parser,
    Map<String, String> params = const {},
    ApiCancelToken? cancelToken,
  }) =>
      _sendSigned(
        method: 'POST',
        path: path,
        params: params,
        parser: parser,
        cancelToken: cancelToken,
      );

  /// Quy trình gửi request có ký: kiểm tra key -> đồng bộ giờ -> ký HMAC -> gọi Dio -> parse.
  Future<Result<T>> _sendSigned<T>({
    required String method,
    required String path,
    required Map<String, String> params,
    required JsonParser<T> parser,
    ApiCancelToken? cancelToken,
  }) async {
    // 1. Chặn sớm nếu chưa cấu hình API key/secret.
    if (!_config.hasBinanceKeys) {
      return const Err(
        Failure.business(
          'Chưa cấu hình BINANCE_API_KEY / BINANCE_API_SECRET.',
        ),
      );
    }

    try {
      // 2. Đồng bộ giờ server lần đầu để tránh lỗi Binance -1021 (lệch đồng hồ máy).
      await _ensureTimeSynced();
      final timestamp =
          DateTime.now().millisecondsSinceEpoch + (_serverTimeOffsetMs ?? 0);

      // 3. Gộp tham số nghiệp vụ với recvWindow và timestamp bắt buộc của Binance.
      final allParams = <String, String>{
        ...params,
        'recvWindow': '5000',
        'timestamp': timestamp.toString(),
      };

      // 4. Tạo queryString chuẩn và ký HMAC-SHA256 bằng API Secret.
      final queryString = _encodeQuery(allParams);
      final signature = _sign(queryString);

      // 5. Nối thẳng queryString + signature vào URL để Dio không tự sắp xếp/encode lại
      // (tránh lỗi -1022 Signature invalid).
      final signedUrl = '$path?$queryString&signature=$signature';

      final response = await _dio.request<dynamic>(
        signedUrl,
        cancelToken: cancelToken,
        options: Options(
          method: method,
          // Header bắt buộc định danh API Key trên Binance.
          headers: {'X-MBX-APIKEY': _config.binanceApiKey},
        ),
      );

      final status = response.statusCode ?? 0;
      if (status < 200 || status >= 300) {
        return Err(
          ErrorMapper.map(
            DioException.badResponse(
              statusCode: status,
              requestOptions: response.requestOptions,
              response: response,
            ),
          ),
        );
      }

      return Ok(parser(response.data));
    } catch (e, s) {
      return Err(ErrorMapper.map(e, s));
    }
  }

  /// Lấy giờ server Binance 1 lần rồi lưu độ lệch.
  Future<void> _ensureTimeSynced() async {
    if (_serverTimeOffsetMs != null) return;
    final res = await _dio.get<dynamic>(ApiEndpoints.binanceTime);
    final serverTime = (res.data as Map?)?['serverTime'];
    if (serverTime is num) {
      _serverTimeOffsetMs =
          serverTime.toInt() - DateTime.now().millisecondsSinceEpoch;
    }
  }

  /// Mã hóa Map thành chuỗi `k1=v1&k2=v2` giữ nguyên thứ tự để ký.
  String _encodeQuery(Map<String, String> params) => params.entries
      .map(
        (e) =>
            '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
      )
      .join('&');

  /// Ký chuỗi query bằng thuật toán HMAC-SHA256 theo tài liệu Binance.
  String _sign(String payload) {
    final hmac = Hmac(sha256, utf8.encode(_config.binanceApiSecret));
    return hmac.convert(utf8.encode(payload)).toString();
  }
}

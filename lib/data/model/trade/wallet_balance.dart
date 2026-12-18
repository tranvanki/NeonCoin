import '../../../core/utils/json_x.dart';

/// Số dư của một đồng tài sản trên Ví Demo (Binance Spot Testnet).
class WalletBalance {
  const WalletBalance({
    required this.asset,
    required this.free,
    required this.locked,
  });

  factory WalletBalance.fromJson(Map<String, dynamic> json) {
    return WalletBalance(
      asset: json.str(['asset']).toUpperCase(),
      free: json.dbl(['free']),
      locked: json.dbl(['locked']),
    );
  }

  final String asset;
  final double free;
  final double locked;

  double get total => free + locked;
}

/// Ảnh chụp toàn bộ Ví Demo trả về từ `GET /api/v1/account/balances`.
class WalletSnapshot {
  const WalletSnapshot({
    required this.environment,
    required this.canTrade,
    required this.balances,
    this.updatedAt,
  });

  factory WalletSnapshot.fromJson(Map<String, dynamic> json) {
    return WalletSnapshot(
      environment: json.str(['environment'], fallback: 'TESTNET'),
      canTrade: json.flag(['canTrade'], fallback: true),
      updatedAt: json.date(['updatedAt']),
      balances: json.modelList(['balances'], WalletBalance.fromJson),
    );
  }

  final String environment;
  final bool canTrade;
  final DateTime? updatedAt;
  final List<WalletBalance> balances;

  double freeOf(String asset) {
    final target = asset.toUpperCase();
    for (final b in balances) {
      if (b.asset == target) return b.free;
    }
    return 0;
  }
}

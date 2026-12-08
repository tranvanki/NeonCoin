import 'package:flutter/material.dart';

/// Bảng màu NeonCoin — phong cách Cold Neon (Electric Blue, Neon Aqua, Ice White).
/// Đổi ở đây là đổi toàn app — màn hình không tự định nghĩa màu rời rạc.
class AppColors {
  const AppColors._();

  // --- Thương hiệu Cold Neon ---------------------------------------------
  static const Color primary = Color(0xFF0066FF);
  static const Color primaryDark = Color(0xFF0047B3);
  static const Color primaryLight = Color(0xFFDDF3FF);
  static const Color primaryLightDark = Color(0xFF102A54);
  static const Color neonAqua = Color(0xFF00E5FF);
  static const Color secondary = Color(0xFF008394);
  static const Color accent = Color(0xFF00C2FF);

  // --- Trạng thái & Xu hướng thị trường ----------------------------------
  static const Color success = Color(0xFF008A78);
  static const Color successDark = Color(0xFF00F0C8);
  static const Color warning = Color(0xFF0369A1);
  static const Color error = Color(0xFFD9264E);
  static const Color errorDark = Color(0xFFFF4D6D);
  static const Color info = Color(0xFF0095FF);

  /// Màu tăng giá theo chế độ sáng/tối (đảm bảo độ tương phản WCAG AA).
  static Color trendUp(bool isDark) => isDark ? successDark : success;

  /// Màu giảm giá theo chế độ sáng/tối (đảm bảo độ tương phản WCAG AA).
  static Color trendDown(bool isDark) => isDark ? errorDark : error;

  // --- Nền sáng (Frosted Aqua-White) -------------------------------------
  static const Color background = Color(0xFFF2F8FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFE4F1FA);
  static const Color divider = Color(0xFFC9E0F0);

  // --- Chữ sáng ----------------------------------------------------------
  static const Color textPrimary = Color(0xFF07162C);
  static const Color textSecondary = Color(0xFF476282);
  static const Color textDisabled = Color(0xFF8AA2BE);
  static const Color textOnPrimary = Color(0xFFF7FDFF);

  // --- Nền tối (Deep Cobalt Midnight) ------------------------------------
  static const Color backgroundDark = Color(0xFF050C1A);
  static const Color surfaceDark = Color(0xFF0B162C);
  static const Color surfaceVariantDark = Color(0xFF122342);
  static const Color dividerDark = Color(0xFF1D3663);

  // --- Chữ tối (Ice Aqua-White) ------------------------------------------
  static const Color textPrimaryDark = Color(0xFFEDF8FF);
  static const Color textSecondaryDark = Color(0xFF8BB0D6);

  // --- Nghiệp vụ ---------------------------------------------------------
  static const Color priceColor = primary;
  static const Color discountBadge = primary;
  static const Color flashSale = Color(0xFF38BDF8);
  static const Color memberGold = Color(0xFF7DD3FC);
  static const Color outOfStock = Color(0xFF64748B);
  static const Color ratingStar = Color(0xFF00E5FF);

  /// Màu nền nhãn trạng thái lệnh/đơn.
  static Color orderStatusColor(String statusCode) => switch (statusCode) {
        'pending' || 'confirmed' => info,
        'awaiting_payment' => warning,
        'paid' || 'packing' || 'shipping' => secondary,
        'completed' => success,
        'cancelled' || 'returned' => error,
        _ => textSecondary,
      };
}

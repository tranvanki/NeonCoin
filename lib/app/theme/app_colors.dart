import 'package:flutter/material.dart';

/// Bảng màu NeonCoin — phong cách Cyberpunk 2077 / Synthwave
/// (Deep Night #0B0C15 · Surface #151829 · Neon Pink #FF2A85 · Electric Cyan #00F0FF).
class AppColors {
  const AppColors._();
  // --- Thương hiệu Synthwave / Cyberpunk 2077 ----------------------------
  static const Color primary = Color(0xFFFF2A85); // Neon Pink (Primary Accent)
  static const Color primaryDark =
      Color(0xFFD41468); // High-contrast Magenta (Light Mode)
  static const Color primaryLight =
      Color(0xFFFFE4F0); // Soft Pink Tint (Light Mode)
  static const Color primaryLightDark =
      Color(0xFF33122A); // Deep Magenta Tint (Dark Mode)
  static const Color neonAqua =
      Color(0xFF00F0FF); // Electric Cyan (Secondary Accent - Dark)
  static const Color secondary =
      Color(0xFF0088A3); // Deep Cyan (Secondary Accent - Light WCAG AA)
  static const Color neonAquaDark = secondary;
  static const Color cyberYellow =
      Color(0xFFFCEE0A); // Cyber Yellow (Tertiary Spark)
  static const Color warningGold = cyberYellow;
  static const Color synthPurple =
      Color(0xFFB56BFF); // Synth Violet (Tertiary Spark)
  static const Color flashSale = synthPurple;
  static const Color accent = cyberYellow;
  // --- Trạng thái & Xu hướng thị trường ----------------------------------
  static const Color success = Color(0xFF00875A);
  static const Color successDark = Color(0xFF00FF9D);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFE11D48);
  static const Color errorDark = Color(0xFFFF3366);
  static const Color sellRed = errorDark;
  static const Color info = Color(0xFF00B8D9);
  static const Color buyGreenSurface = Color(0xFF10302B);
  static const Color sellRedSurface = Color(0xFF2E1322);

  /// Màu tăng giá theo chế độ sáng/tối (đảm bảo độ tương phản WCAG AA).
  static Color trendUp(bool isDark) => isDark ? successDark : success;

  /// Màu giảm giá theo chế độ sáng/tối (đảm bảo độ tương phản WCAG AA).
  static Color trendDown(bool isDark) => isDark ? errorDark : error;
  // --- Nền tối (Reconciled Cyberpunk Slate Hierarchy) ---------------------
  // Canvas #0B0C15 -> Surface #151829 -> Card #182030 -> Elevated #1E283D -> Variant #222D42 -> Border #263147
  static const Color bgDark = Color.fromARGB(255, 17, 17, 18);
  static const Color backgroundDark = Color.fromARGB(255, 40, 40, 42);
  static const Color surfaceDark = Color(0xFF151829);
  static const Color cardDark = Color(0xFF182030);
  static const Color cardDarkElevated = Color(0xFF1E283D);
  static const Color surfaceVariantDark = Color.fromARGB(255, 81, 81, 83);
  static const Color borderDark = Color(0xFF263147);
  static const Color dividerDark = Color(0xFF263147);
  // --- Nền sáng (Clean Vapor Mist) ---------------------------------------
  static const Color background = Color(0xFFF4F5FA);
  static const Color bgLight = background;
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceLight = surface;
  static const Color cardLight = surface;
  static const Color surfaceVariant = Color(0xFFE9ECF5);
  static const Color surfaceVariantLight = surfaceVariant;
  static const Color divider = Color(0xFFD3D9EC);
  static const Color borderLight = divider;
  // --- Chữ & Tương phản (WCAG AA) ----------------------------------------
  static const Color textPrimaryDark = Color(0xFFF8FAFC);
  static const Color textPrimaryLight = Color(0xFF0B0C15);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color textSecondaryLight = Color(0xFF4A5568);
  static const Color textSecondary = textSecondaryLight;
  static const Color textMutedDark = Color(0xFF8496B0);
  static const Color textDisabled = Color(0xFF7B879E);
  static const Color textOnAccent = Color(0xFF0B0C15);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  // --- Quick Action Gradients (Home Screen) ------------------------------
  static const Color actionSwapStart = primary;
  static const Color actionSwapEnd = primaryDark;
  static const Color actionStarStart = Color(0xFFE09100);
  static const Color actionStarEnd = Color(0xFFB45309);
  static const Color actionOrderStart = Color(0xFF00A3C4);
  static const Color actionOrderEnd = Color(0xFF006E90);
  static const Color actionWalletStart = Color(0xFF8B46FF);
  static const Color actionWalletEnd = Color(0xFF5B21B6);
}

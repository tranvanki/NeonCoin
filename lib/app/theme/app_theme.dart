import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_dimens.dart';

/// Theme sáng/tối của app. Màn hình lấy style từ `Theme.of(context)`,
/// không tự dựng TextStyle rời rạc.
class AppTheme {
  const AppTheme._();

  static ThemeData light() => _base(Brightness.light);
  static ThemeData dark() => _base(Brightness.dark);

  static ThemeData _base(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primaryAccent = isDark ? AppColors.neonAqua : AppColors.neonAquaDark;
    final onPrimaryColor =
        isDark ? AppColors.textOnAccent : AppColors.textOnPrimary;
    final backgroundColor = isDark ? AppColors.bgDark : AppColors.bgLight;
    final navSurfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final cardColor = isDark ? AppColors.cardDark : AppColors.cardLight;
    final elevatedColor =
        isDark ? AppColors.cardDarkElevated : AppColors.surfaceVariantLight;
    final textColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final subTextColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final dividerColor = isDark ? AppColors.dividerDark : AppColors.borderLight;
    final errorColor = AppColors.trendDown(isDark);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.neonAqua,
      brightness: brightness,
      primary: primaryAccent,
      onPrimary: onPrimaryColor,
      primaryContainer:
          isDark ? AppColors.primaryLightDark : AppColors.primaryLight,
      onPrimaryContainer: textColor,
      secondary: AppColors.neonAquaDark,
      onSecondary: AppColors.textOnPrimary,
      tertiary: AppColors.warningGold,
      error: errorColor,
      surface: cardColor,
      onSurface: textColor,
      onSurfaceVariant: subTextColor,
      surfaceContainerHighest: elevatedColor,
      outline: borderColor,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: backgroundColor,
      dividerColor: dividerColor,
      fontFamily: null,

      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: isDark ? backgroundColor : navSurfaceColor,
        foregroundColor: textColor,
        iconTheme: IconThemeData(color: textColor),
        actionsIconTheme: IconThemeData(color: textColor),
        shape: Border(bottom: BorderSide(color: dividerColor)),
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        titleTextStyle: TextStyle(
          color: textColor,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),

      textTheme: _textTheme(textColor, subTextColor),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          backgroundColor: primaryAccent,
          foregroundColor: onPrimaryColor,
          disabledBackgroundColor: elevatedColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          backgroundColor: primaryAccent,
          foregroundColor: onPrimaryColor,
          disabledBackgroundColor: elevatedColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          foregroundColor: primaryAccent,
          side: BorderSide(color: primaryAccent.withValues(alpha: 0.75)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryAccent,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: elevatedColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: primaryAccent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: errorColor),
        ),
        hintStyle: TextStyle(
          color: isDark ? AppColors.textMutedDark : subTextColor,
          fontSize: 14,
        ),
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: borderColor),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: cardColor,
        selectedColor:
            isDark ? AppColors.primaryLightDark : AppColors.primaryLight,
        secondarySelectedColor:
            isDark ? AppColors.primaryLightDark : AppColors.primaryLight,
        checkmarkColor: primaryAccent,
        iconTheme: IconThemeData(color: primaryAccent, size: 18),
        labelStyle: TextStyle(color: textColor, fontSize: 13),
        secondaryLabelStyle: TextStyle(
          color: primaryAccent,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          side: BorderSide(color: borderColor),
        ),
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        type: BottomNavigationBarType.fixed,
        backgroundColor: navSurfaceColor,
        selectedItemColor: primaryAccent,
        unselectedItemColor: subTextColor,
        selectedLabelStyle:
            const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
        elevation: 0,
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
        showDragHandle: true,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: borderColor),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor:
            isDark ? AppColors.cardDarkElevated : AppColors.textPrimaryLight,
        contentTextStyle: const TextStyle(color: AppColors.textOnPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),

      tabBarTheme: TabBarThemeData(
        labelColor: primaryAccent,
        unselectedLabelColor: subTextColor,
        indicatorColor: primaryAccent,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(color: primaryAccent),

      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static TextTheme _textTheme(Color primary, Color secondary) => TextTheme(
        displayLarge: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: primary,
        ),
        headlineMedium: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: primary,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: primary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: primary,
        ),
        titleSmall: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: primary,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: primary),
        bodyMedium: TextStyle(fontSize: 14, color: primary),
        bodySmall: TextStyle(fontSize: 12, color: secondary),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: primary,
        ),
        labelSmall: TextStyle(fontSize: 11, color: secondary),
      );
}

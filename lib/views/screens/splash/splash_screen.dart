import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';

/// Màn hình chờ trong lúc bootstrap nạp phiên đăng nhập và cấu hình.
///
/// Không gọi API ở đây — việc đó do [AppBootstrap] làm trước khi dựng app;
/// màn này chỉ tồn tại cho khoảnh khắc router quyết định đi đâu.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0A1C3A),
              AppColors.backgroundDark,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.primaryLightDark,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.neonAqua.withValues(alpha: 0.55),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.neonAqua.withValues(alpha: 0.25),
                      blurRadius: 24,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.currency_bitcoin_rounded,
                  size: 48,
                  color: AppColors.neonAqua,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const Text(
                'NeonCoin',
                style: TextStyle(
                  color: AppColors.textPrimaryDark,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.neonAqua,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

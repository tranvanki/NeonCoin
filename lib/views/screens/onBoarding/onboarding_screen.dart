import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/config/app_constants.dart';
import '../../../core/storage/local_storage.dart';

/// Giới thiệu một lần trong lần mở app đầu tiên.
///
/// Router chuyển hướng tới đây khi [AppConstants.kOnboardingSeen] còn `false`;
/// bấm nút sẽ ghi cờ và vào thẳng tab Home.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  Future<void> _start(BuildContext context) async {
    await context
        .read<LocalStorage>()
        .setBool(AppConstants.kOnboardingSeen, value: true);
    if (context.mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.neonAqua : AppColors.primary;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.primaryLightDark
                      : AppColors.primaryLight,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.currency_bitcoin,
                  size: 56,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Text(
                'NeonCoin',
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Theo dõi giá, khối lượng và biến động của hàng nghìn '
                'token theo thời gian thực.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const _FeatureRow(
                icon: Icons.trending_up_rounded,
                text: 'Bảng giá và xu hướng thị trường',
              ),
              const SizedBox(height: AppSpacing.md),
              const _FeatureRow(
                icon: Icons.search_rounded,
                text: 'Tìm kiếm token tức thì',
              ),
              const SizedBox(height: AppSpacing.md),
              const _FeatureRow(
                icon: Icons.insights_rounded,
                text: 'Biểu đồ lịch sử giá',
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: AppSizes.buttonHeight,
                child: FilledButton(
                  onPressed: () => _start(context),
                  child: const Text('Khám phá thị trường'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Một dòng giới thiệu tính năng gồm biểu tượng và mô tả ngắn.
class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Icon(icon, color: isDark ? AppColors.neonAqua : AppColors.primaryDark),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    );
  }
}

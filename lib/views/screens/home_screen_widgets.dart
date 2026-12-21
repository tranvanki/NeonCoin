import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hhmmobile/app/router/app_routes.dart';
import 'package:hhmmobile/app/theme/app_colors.dart';
import 'package:hhmmobile/app/theme/app_dimens.dart';
import 'package:hhmmobile/core/utils/formatters.dart';
import 'package:hhmmobile/data/model/crypto/coin_market.dart';
import 'package:hhmmobile/data/model/system/global_stats.dart';
import 'package:hhmmobile/views/widgets/coin_logo.dart';
import 'package:hhmmobile/views/widgets/sparkline.dart';

class HomeUserAvatar extends StatelessWidget {
  const HomeUserAvatar({
    super.key,
    required this.displayName,
    required this.onTap,
  });

  final String? displayName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = (displayName ?? '').trim();
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: CircleAvatar(
        radius: 20,
        backgroundColor: AppColors.surfaceVariantLight,
        child: Text(
          name.isEmpty ? ' ' : name.substring(0, 1).toUpperCase(),
          style: const TextStyle(
            color: AppColors.textPrimaryLight,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class HomeOverviewCard extends StatelessWidget {
  const HomeOverviewCard({
    super.key,
    required this.global,
    required this.isRealtime,
    required this.onTap,
  });

  final GlobalStats? global;
  final bool isRealtime;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.neonAqua : AppColors.neonAquaDark;
    final labelColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final valueColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final marketCap = global?.totalMarketCap['usd'];
    final capChange = global?.marketCapChangePercentage24hUsd;
    final volume = global?.totalVolume['usd'];
    final dominance = global?.btcDominance;
    final capChangeColor = capChange == null
        ? labelColor
        : capChange >= 0
            ? AppColors.trendUp(isDark)
            : AppColors.trendDown(isDark);
    final borderRadius = BorderRadius.circular(AppRadius.lg);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
        borderRadius: borderRadius,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        isRealtime ? '● LIVE' : '● API',
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Thống kê toàn cầu',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _HomeMarketMetric(
                        label: 'Vốn hóa toàn cầu',
                        value: Formatters.usdCompact(marketCap),
                        detail: capChange == null
                            ? '—'
                            : '${capChange >= 0 ? '+' : ''}${capChange.toStringAsFixed(2)}%',
                        detailColor: capChangeColor,
                        labelColor: labelColor,
                        valueColor: valueColor,
                      ),
                    ),
                    SizedBox(
                      height: 82,
                      child: VerticalDivider(
                        width: AppSpacing.xl,
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                      ),
                    ),
                    Expanded(
                      child: _HomeMarketMetric(
                        label: 'Khối lượng 24h',
                        value: Formatters.usdCompact(volume),
                        detail:
                            'BTC Dominance: ${dominance?.toStringAsFixed(1) ?? '—'}${dominance == null ? '' : '%'}',
                        detailColor: labelColor,
                        labelColor: labelColor,
                        valueColor: valueColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeMarketMetric extends StatelessWidget {
  const _HomeMarketMetric({
    required this.label,
    required this.value,
    required this.detail,
    required this.detailColor,
    required this.labelColor,
    required this.valueColor,
  });

  final String label;
  final String value;
  final String detail;
  final Color detailColor;
  final Color labelColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: labelColor, fontSize: 12),
        ),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: detailColor, fontSize: 12),
        ),
      ],
    );
  }
}

class HomeQuickAction extends StatelessWidget {
  const HomeQuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(AppRadius.lg);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: borderRadius,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.md,
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: color.withValues(alpha: 0.36),
                  child: Icon(icon, size: 21, color: color),
                ),
                const SizedBox(height: AppSpacing.sm),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeCoinData {
  const HomeCoinData({
    required this.rank,
    required this.id,
    required this.symbol,
    required this.name,
    required this.priceText,
    required this.changePercent,
    required this.sparkline,
    this.imageUrl = '',
    this.marketModel,
  });

  factory HomeCoinData.fromMarketModel(
    CoinMarketModel coin, {
    required int rank,
    double? currentPrice,
    double? changePercent,
  }) {
    return HomeCoinData(
      rank: rank,
      id: coin.id,
      symbol: coin.symbol.toUpperCase(),
      name: coin.name,
      priceText: Formatters.usd(currentPrice ?? coin.currentPrice),
      changePercent: changePercent ?? coin.priceChangePercentage24h,
      sparkline: coin.sparklineIn7d?.price ?? const <double>[],
      imageUrl: coin.image,
      marketModel: coin,
    );
  }

  final int rank;
  final String id;
  final String symbol;
  final String name;
  final String priceText;
  final double? changePercent;
  final List<double> sparkline;
  final String imageUrl;
  final CoinMarketModel? marketModel;
}

class HomeTrendingCoinTile extends StatelessWidget {
  const HomeTrendingCoinTile({super.key, required this.data});

  final HomeCoinData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final changePercent = data.changePercent;
    final isUp = changePercent != null && changePercent >= 0;
    final rankColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final changeColor = changePercent == null
        ? rankColor
        : isUp
            ? AppColors.trendUp(isDark)
            : AppColors.trendDown(isDark);
    final borderRadius = BorderRadius.circular(AppRadius.lg);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: borderRadius,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: () => context.push(
            AppRoutes.coinDetailPath(data.id),
            extra: data.marketModel,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  child: Text(
                    '${data.rank}',
                    style: TextStyle(color: rankColor),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                CoinLogo(
                  imageUrl: data.imageUrl,
                  symbol: data.symbol,
                  size: 36,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.symbol,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        data.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Center(
                    child: data.sparkline.length < 2
                        ? const SizedBox(width: 70, height: 30)
                        : Sparkline(
                            prices: data.sparkline,
                            width: 70,
                            height: 30,
                          ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          data.priceText,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: changeColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xxs,
                          ),
                          child: Text(
                            changePercent == null
                                ? '—'
                                : '${isUp ? '+' : ''}${changePercent.toStringAsFixed(2)}%',
                            style: TextStyle(
                              color: changeColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

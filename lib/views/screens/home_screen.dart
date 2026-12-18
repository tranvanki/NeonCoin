import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hhmmobile/app/router/app_routes.dart';
import 'package:hhmmobile/app/theme/app_colors.dart';
import 'package:hhmmobile/app/theme/app_dimens.dart';
import 'package:hhmmobile/data/model/crypto/coin_market.dart';
import 'package:hhmmobile/providers/auth_provider.dart';
import 'package:hhmmobile/providers/home_provider.dart';
import 'package:hhmmobile/views/screens/home_screen_widgets.dart';
import 'package:hhmmobile/views/widgets/common/search_widget.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeProvider? _homeProvider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final home = Provider.of<HomeProvider?>(context, listen: false);
      _homeProvider = home;
      if (home != null) unawaited(home.init());
    });
  }

  @override
  void dispose() {
    _homeProvider?.stopRealtime();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final home = Provider.of<HomeProvider?>(context, listen: false);
    if (home != null) await home.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.neonAqua : AppColors.neonAquaDark;
    final auth = Provider.of<AuthProvider?>(context);
    final home = Provider.of<HomeProvider?>(context);
    final global = home?.global;
    final coins = home?.trendingCoins ?? const <CoinMarketModel>[];
    final trending = [
      for (final (index, coin) in coins.take(3).indexed)
        HomeCoinData.fromMarketModel(
          coin,
          rank: index + 1,
          currentPrice: home?.realtimeQuotes[coin.symbol.toUpperCase()]?.price,
          changePercent:
              home?.realtimeQuotes[coin.symbol.toUpperCase()]?.changePercent,
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: AppSpacing.screenPadding,
        toolbarHeight: 62,
        title: Row(
          children: [
            HomeUserAvatar(
              displayName: auth?.user?.displayName,
              onTap: () => context.go(AppRoutes.account),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SearchWidget(
                hintText: 'Tìm kiếm coin, xu thế...',
                icon: Icons.search_rounded,
                onTap: () => context.push(AppRoutes.search),
              ),
            ),
            IconButton(
              tooltip: 'Quét mã QR',
              onPressed: () => context.push(AppRoutes.search),
              icon: const Icon(Icons.qr_code_scanner_rounded),
            ),
            IconButton(
              tooltip: 'Thông báo',
              onPressed: () => context.go(AppRoutes.account),
              icon: Badge(
                smallSize: 8,
                backgroundColor: AppColors.sellRed,
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        color: accentColor,
        onRefresh: _onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.lg,
            AppSpacing.screenPadding,
            AppSpacing.xxl,
          ),
          children: [
            HomeOverviewCard(
              global: global,
              isRealtime: home?.isRealtime ?? false,
              onTap: () => context.push(AppRoutes.global),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: HomeQuickAction(
                    icon: Icons.swap_horiz_rounded,
                    label: 'Mua/Bán',
                    color: accentColor,
                    onTap: () => context.go(AppRoutes.market),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: HomeQuickAction(
                    icon: Icons.star_border_rounded,
                    label: 'Theo dõi',
                    color: const Color(0xFFFFC857),
                    onTap: () => context.go(AppRoutes.watchlist),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: HomeQuickAction(
                    icon: Icons.receipt_long_outlined,
                    label: 'Lịch sử lệnh',
                    color: const Color(0xFF42BDE8),
                    onTap: () => context.push(AppRoutes.orders),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: HomeQuickAction(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Ví Demo',
                    color: const Color(0xFF8F83F7),
                    onTap: () => context.go(AppRoutes.account),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Icon(
                  Icons.bolt_rounded,
                  color: accentColor,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Top 3 thịnh hành',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.market),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Xem tất cả'),
                      SizedBox(width: AppSpacing.xs),
                      Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            for (var i = 0; i < trending.length; i++) ...[
              HomeTrendingCoinTile(data: trending[i]),
              if (i < trending.length - 1)
                const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}

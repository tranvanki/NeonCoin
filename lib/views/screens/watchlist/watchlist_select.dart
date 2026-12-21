import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/utils/extensions/context_x.dart';
import '../../../data/repository/coin_repository.dart';
import '../../../providers/base_view_model.dart';
import '../../../providers/watchlist_provider.dart';
import '../../../providers/watchlist_select_provider.dart';
import '../../widgets/coin_logo.dart';
import '../../widgets/state/state_views.dart';

/// Màn chọn nhiều coin cho Watchlist (lọc coin chuẩn Binance Spot + phân trang).
class WatchlistSelect extends StatefulWidget {
  const WatchlistSelect({super.key});

  @override
  State<WatchlistSelect> createState() => _WatchlistSelectState();
}

class _WatchlistSelectState extends State<WatchlistSelect> {
  static const double _loadMoreThreshold = 300;

  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<WatchlistSelectProvider>().init());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggle(String id) {
    setState(() {
      if (!_selectedIds.add(id)) {
        _selectedIds.remove(id);
      }
    });
  }

  void _clearSearch(WatchlistSelectProvider provider) {
    _searchController.clear();
    provider.setQuery('');
  }

  bool _onScroll(
    ScrollNotification notification,
    WatchlistSelectProvider provider,
  ) {
    if (notification.metrics.extentAfter < _loadMoreThreshold) {
      unawaited(provider.loadMore());
    }
    return false;
  }

  Future<void> _save() async {
    final watchlist = context.read<WatchListProvider>();
    final ok = await watchlist.addCoin(_selectedIds.toList());
    if (!mounted) return;
    if (!ok) {
      context.showFailure(watchlist.failure);
      watchlist.clearFailure();
      return;
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WatchlistSelectProvider>();
    final watchlist = context.watch<WatchListProvider>();

    return Scaffold(
      // resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Chọn coin theo dõi')),
      body: SafeArea(
        bottom: true,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: provider.setQuery,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: 'Tìm coin Binance Spot (VD: BTC, SOL...)',
                  suffixIcon: provider.hasQuery
                      ? IconButton(
                          tooltip: 'Xoá từ khoá',
                          onPressed: () => _clearSearch(provider),
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              ),
            ),
            // if (provider.isSearching)
            //   const LinearProgressIndicator(minHeight: 2),
            Expanded(child: _body(provider, watchlist)),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                      _selectedIds.isEmpty || watchlist.isBusy ? null : _save,
                  child: Text(
                    'Thêm ${_selectedIds.length} coin vào watchlist',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(
    WatchlistSelectProvider provider,
    WatchListProvider watchlist,
  ) {
    return switch (provider.state) {
      ViewState.idle ||
      ViewState.loading =>
        const LoadingView(message: 'Đang tải danh sách coin chuẩn...'),
      ViewState.error => ErrorView(
          failure: provider.failure,
          onRetry: provider.loadFirstPage,
        ),
      ViewState.empty => const EmptyView(
          title: 'Không có coin',
          message: 'Không tải được danh sách coin.',
          icon: Icons.currency_bitcoin_rounded,
        ),
      ViewState.ready => _coinList(provider, watchlist),
    };
  }

  Widget _coinList(
    WatchlistSelectProvider provider,
    WatchListProvider watchlist,
  ) {
    final coins = provider.coins;
    if (coins.isEmpty) {
      return EmptyView(
        title: 'Không tìm thấy',
        message: 'Không có coin Binance Spot nào khớp "${provider.query}".',
        icon: Icons.search_off_rounded,
        actionLabel: 'Xoá tìm kiếm',
        onAction: () => _clearSearch(provider),
      );
    }

    final itemCount =
        coins.length + (provider.hasMore && provider.isBusy ? 1 : 0);

    return NotificationListener<ScrollNotification>(
      onNotification: (n) => _onScroll(n, provider),
      child: ListView.separated(
        itemCount: itemCount,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, index) {
          if (index >= coins.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Center(
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }

          final coin = coins[index];
          final alreadyWatched = watchlist.isWatching(coin.id);
          return CoinSelectTile(
            coin: coin,
            alreadyWatched: alreadyWatched,
            selected: alreadyWatched || _selectedIds.contains(coin.id),
            onTap: alreadyWatched ? null : () => _toggle(coin.id),
          );
        },
      ),
    );
  }
}

/// Một dòng chọn coin: Logo + Mã + Hạng vốn hóa + Trạng thái chọn / đã theo dõi.
class CoinSelectTile extends StatelessWidget {
  const CoinSelectTile({
    super.key,
    required this.coin,
    required this.selected,
    required this.alreadyWatched,
    required this.onTap,
  });

  final SelectableCoin coin;
  final bool selected;
  final bool alreadyWatched;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final rank = coin.marketCapRank;

    return ListTile(
      enabled: !alreadyWatched,
      onTap: onTap,
      leading: CoinLogo(
        imageUrl: coin.imageUrl,
        symbol: coin.symbol,
        size: 36,
      ),
      title: Row(
        children: [
          Text(coin.symbol, style: context.textStyles.titleSmall),
          if (rank != null && rank > 0) ...[
            const SizedBox(width: AppSpacing.xs),
            Text('#$rank', style: context.textStyles.bodySmall),
          ],
        ],
      ),
      subtitle: Text(
        alreadyWatched ? '${coin.name} · Đang theo dõi' : coin.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(
        alreadyWatched
            ? Icons.star_rounded
            : selected
                ? Icons.check_circle_rounded
                : Icons.add_circle_outline_rounded,
        color: selected ? AppColors.accent : null,
      ),
    );
  }
}

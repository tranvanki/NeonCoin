import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hhmmobile/app/di/service_locator.dart';
import 'package:hhmmobile/app/router/app_routes.dart';
import 'package:hhmmobile/app/theme/app_colors.dart';
import 'package:hhmmobile/app/theme/app_dimens.dart';
import 'package:hhmmobile/core/network/api_client.dart';
import 'package:hhmmobile/data/repository/coin_repository.dart';

/// Model gọn cho kết quả từ CoinGecko `/search` hoặc `/search/trending`
class SearchCoinItem {
  const SearchCoinItem({
    required this.id,
    required this.symbol,
    required this.name,
    this.thumbUrl,
    this.marketCapRank,
  });

  final String id;
  final String symbol;
  final String name;
  final String? thumbUrl;
  final int? marketCapRank;
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  ApiCancelToken? _cancelToken;

  String _query = '';
  bool _loading = false;
  String? _error;

  final List<String> _recentQueries = ['BTC', 'ETH', 'SOL'];
  final List<SearchCoinItem> _trending = const [
    SearchCoinItem(
        id: 'bitcoin', symbol: 'BTC', name: 'Bitcoin', marketCapRank: 1),
    SearchCoinItem(
        id: 'ethereum', symbol: 'ETH', name: 'Ethereum', marketCapRank: 2),
    SearchCoinItem(
        id: 'solana', symbol: 'SOL', name: 'Solana', marketCapRank: 5),
    SearchCoinItem(
        id: 'binancecoin', symbol: 'BNB', name: 'BNB', marketCapRank: 4),
  ];

  List<SearchCoinItem> _results = [];

  @override
  void dispose() {
    _debounce?.cancel();
    _cancelToken?.cancel('dispose');
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    final trimmed = value.trim();
    setState(() => _query = trimmed);

    _debounce?.cancel();
    _cancelToken?.cancel('new_query');
    if (trimmed.isEmpty) {
      setState(() {
        _results = [];
        _loading = false;
        _error = null;
      });
      return;
    }

    // Chờ 350ms sau khi ngừng gõ mới gọi API
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _performSearch(trimmed);
    });
  }

  Future<void> _performSearch(String keyword) async {
    _cancelToken?.cancel('new_search');
    final token = ApiCancelToken();
    _cancelToken = token;

    setState(() {
      _loading = true;
      _error = null;
    });

    final repo = sl<CoinRepository>();
    final binanceSymbols = await repo.getBinanceWhitelist(cancelToken: token);
    final result = await repo.searchCoins(keyword, cancelToken: token);
    if (!mounted || keyword != _query) return;

    result.fold(
      onOk: (coins) {
        final filtered = CoinRepository.rankAndFilterCoins(
          source: coins,
          keyword: keyword,
          binanceSymbols: binanceSymbols,
        );
        setState(() {
          _results = filtered
              .map(
                (c) => SearchCoinItem(
                  id: c.id,
                  symbol: c.symbol,
                  name: c.name,
                  thumbUrl: c.imageUrl,
                  marketCapRank: c.marketCapRank,
                ),
              )
              .toList(growable: false);
          _loading = false;
        });
      },
      onErr: (failure) {
        if (failure.isCancelled) return;
        setState(() {
          _error = failure.message;
          _loading = false;
        });
      },
    );
  }

  void _openCoin(SearchCoinItem coin) {
    if (!_recentQueries.contains(coin.symbol.toUpperCase())) {
      _recentQueries.insert(0, coin.symbol.toUpperCase());
      if (_recentQueries.length > 8) _recentQueries.removeLast();
    }
    context.push(AppRoutes.coinDetailPath(coin.id));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hintColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    final iconColor = isDark ? AppColors.neonAqua : AppColors.primary;
    final borderColor =
        isDark ? AppColors.neonAqua.withValues(alpha: 0.35) : AppColors.divider;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: AppSpacing.md),
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              color: isDark
                  ? AppColors.surfaceVariantDark
                  : AppColors.surfaceVariant,
              border: Border.all(color: borderColor),
            ),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onQueryChanged,
              onSubmitted: _performSearch,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Tìm kiếm coin, xu thế...',
                hintStyle: TextStyle(fontSize: 14, color: hintColor),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                prefixIcon:
                    Icon(Icons.search_rounded, size: 20, color: iconColor),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close_rounded,
                            size: 18, color: hintColor),
                        onPressed: () {
                          _controller.clear();
                          _onQueryChanged('');
                        },
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
      body: _buildBody(context, hintColor),
    );
  }

  Widget _buildBody(BuildContext context, Color hintColor) {
    // 1. Chưa nhập từ khóa -> Hiện Tìm kiếm gần đây + Xu thế
    if (_query.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (_recentQueries.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tìm kiếm gần đây',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                TextButton(
                  onPressed: () => setState(_recentQueries.clear),
                  child: const Text('Xóa'),
                ),
              ],
            ),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: _recentQueries.map((term) {
                return ActionChip(
                  label: Text(term),
                  onPressed: () {
                    _controller.text = term;
                    _controller.selection = TextSelection.fromPosition(
                      TextPosition(offset: term.length),
                    );
                    _onQueryChanged(term);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          Text(
            '🔥 Xu thế tìm kiếm',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          ..._trending.map((coin) => _SearchResultTile(
                coin: coin,
                onTap: () => _openCoin(coin),
              )),
        ],
      );
    }

    // 2. Đang gọi API
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    // 3. Có lỗi mạng / Rate limit
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: TextStyle(color: hintColor)),
            const SizedBox(height: AppSpacing.sm),
            FilledButton(
              onPressed: () => _performSearch(_query),
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    // 4. Không có kết quả
    if (_results.isEmpty) {
      return Center(
        child: Text(
          'Không tìm thấy kết quả cho "$_query"',
          style: TextStyle(color: hintColor),
        ),
      );
    }

    // 5. Danh sách kết quả
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: _results.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final coin = _results[index];
        return _SearchResultTile(
          coin: coin,
          onTap: () => _openCoin(coin),
        );
      },
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({required this.coin, required this.onTap});

  final SearchCoinItem coin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        radius: 18,
        backgroundImage:
            coin.thumbUrl != null ? NetworkImage(coin.thumbUrl!) : null,
        child: coin.thumbUrl == null
            ? Text(
                coin.symbol.substring(0, 1).toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.bold),
              )
            : null,
      ),
      title: Text(
        coin.symbol.toUpperCase(),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(coin.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: coin.marketCapRank != null
          ? Text(
              '#${coin.marketCapRank}',
              style: Theme.of(context).textTheme.bodySmall,
            )
          : null,
    );
  }
}

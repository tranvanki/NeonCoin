import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/utils/extensions/context_x.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/model/trade/trade_order.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/wallet_provider.dart';
import '../../widgets/state/state_views.dart';

/// Màn hình xem Lịch sử lệnh giao dịch Testnet từ PostgreSQL và đối chiếu trực tiếp với Binance.
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = Provider.of<AuthProvider?>(context, listen: false);
      if (auth == null || auth.isAuthenticated) {
        context.read<WalletProvider>().loadOrders();
      }
    });
  }

  Future<void> _reconcile(WalletProvider provider, TradeOrder order) async {
    final updated = await provider.reconcileOrder(order.id);
    if (!mounted) return;
    if (updated == null) {
      context.showFailure(provider.failure);
      provider.clearFailure();
      return;
    }
    context.showSuccess(
      'Đã đối chiếu lệnh ${updated.symbol}: trạng thái ${updated.status}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();
    final orders = wallet.orders;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch sử lệnh Testnet'),
        actions: [
          IconButton(
            tooltip: 'Làm mới & Đối chiếu',
            onPressed: () => wallet.loadOrders(),
            icon: const Icon(Icons.sync_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: orders.isEmpty
            ? const EmptyView(
                icon: Icons.receipt_long_outlined,
                title: 'Chưa có lệnh giao dịch',
                message:
                    'Các lệnh Mua/Bán trên Binance Spot Testnet của tài khoản bạn sẽ hiển thị tại đây.',
              )
            : RefreshIndicator(
                onRefresh: wallet.loadOrders,
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  itemCount: orders.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    final isReconciling =
                        wallet.reconcilingOrderId == order.id;
                    return _OrderHistoryTile(
                      order: order,
                      isReconciling: isReconciling,
                      onReconcile: () => _reconcile(wallet, order),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class _OrderHistoryTile extends StatelessWidget {
  const _OrderHistoryTile({
    required this.order,
    required this.isReconciling,
    required this.onReconcile,
  });

  final TradeOrder order;
  final bool isReconciling;
  final VoidCallback onReconcile;

  Color _statusColor(String status) {
    return switch (status) {
      'FILLED' => AppColors.success,
      'NEW' || 'PARTIALLY_FILLED' => Colors.blueAccent,
      'UNKNOWN' => Colors.orange,
      'REJECTED' || 'CANCELED' || 'EXPIRED_UNSENT' => AppColors.error,
      _ => Colors.grey,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBuy = order.side == 'BUY';
    final sideColor = isBuy ? AppColors.success : AppColors.error;
    final statusColor = _statusColor(order.status);
    final needsReconcile = order.isIndeterminate || order.isOpen;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: sideColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${order.side} · ${order.type}',
                    style: TextStyle(
                      color: sideColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    order.symbol,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    order.status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Khớp: ${order.executedQty} · Giá trị: ${Formatters.usd(order.cummulativeQuoteQty)}'
              '${order.price != null ? ' · Giá đặt: ${Formatters.usd(order.price)}' : ''}',
              style: theme.textTheme.bodyMedium,
            ),
            if (order.exchangeOrderId != null)
              Text(
                'Binance Order #${order.exchangeOrderId}',
                style: theme.textTheme.bodySmall,
              ),
            if (order.errorMessage != null && order.errorMessage!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  order.errorMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: statusColor,
                  ),
                ),
              ),
            if (needsReconcile)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: isReconciling ? null : onReconcile,
                  icon: isReconciling
                      ? const SizedBox.square(
                          dimension: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.fact_check_outlined, size: 16),
                  label: Text(
                    order.isIndeterminate
                        ? 'Đối chiếu Binance trước khi thử lại'
                        : 'Cập nhật trạng thái từ Binance',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/utils/extensions/context_x.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/model/crypto/coin_market.dart';
import '../../../data/repository/trade_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/sell_coin_provider.dart';
import '../../widgets/coin_logo.dart';

/// Bảng màu Elevated Dark Slate cho màn hình Đặt lệnh Mua/Bán Spot Testnet.
class _TradePalette {
  const _TradePalette._();

  static const Color background = Color(0xFF0F141F);
  static const Color surface = Color(0xFF182030);
  static const Color border = Color(0xFF263147);
  static const Color pillFill = Color(0xFF1E283D);
  static const Color badgeFill = Color(0xFF222D42);
  static const Color badgeBorder = Color(0xFF31405C);
  static const Color cyanAccent = Color(0xFF00D2FF);
  static const Color buyGreen = Color(0xFF0ECB81);
  static const Color sellRed = Color(0xFFF6465D);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];
}

/// Màn hình đặt lệnh Mua & Bán coin sang USDT qua NeonCoin Server -> Binance Spot Testnet.
class SellCoinScreen extends StatefulWidget {
  const SellCoinScreen({
    super.key,
    required this.coin,
    this.initialSide = TradeSide.sell,
  });

  final CoinMarketModel coin;
  final TradeSide initialSide;

  @override
  State<SellCoinScreen> createState() => _SellCoinScreenState();
}

class _SellCoinScreenState extends State<SellCoinScreen> {
  static const double _feeRate = 0.001; // Phí giao dịch Spot tiêu chuẩn 0.1%

  final TextEditingController _qtyController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final FocusNode _qtyFocus = FocusNode();
  final FocusNode _priceFocus = FocusNode();

  double? _selectedPercent;

  @override
  void initState() {
    super.initState();
    final current = widget.coin.currentPrice;
    if (current != null && current > 0) {
      _priceController.text = current.toString();
    }
    _qtyFocus.addListener(_onFocusChange);
    _priceFocus.addListener(_onFocusChange);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<SellCoinProvider>();
      if (vm.side != widget.initialSide) {
        vm.setSide(widget.initialSide, coinSymbol: widget.coin.symbol);
      } else {
        vm.loadBalance(widget.coin.symbol);
      }
    });
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _qtyFocus
      ..removeListener(_onFocusChange)
      ..dispose();
    _priceFocus
      ..removeListener(_onFocusChange)
      ..dispose();
    _qtyController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  String _formatBalance(double balance) {
    if (balance <= 0) return '0.0';
    return balance.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  String _formatCoinQty(double qty) {
    if (qty <= 0) return '0';
    return qty.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// Điền nhanh số lượng theo % số dư khả dụng (25%, 50%, 75%, 100%).
  void _applyPercent(
    double percent,
    SellCoinProvider viewModel,
    double? limitPrice,
  ) {
    final available = viewModel.availableBalance;
    setState(() {
      _selectedPercent = percent;
      viewModel.invalidateDraftKey();
      if (available <= 0) return;

      if (viewModel.side == TradeSide.buy &&
          viewModel.orderType == SellOrderType.market) {
        // Market Buy: ô chính nhập số tiền USDT (quoteOrderQty).
        final quoteAmount = available * percent;
        _qtyController.text =
            quoteAmount.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
      } else if (viewModel.side == TradeSide.buy &&
          viewModel.orderType == SellOrderType.limit) {
        // Limit Buy: ô chính nhập số lượng coin mua được bằng % USDT khả dụng.
        final price = limitPrice ?? widget.coin.currentPrice ?? 0;
        if (price > 0) {
          final buyQty = (available * percent) / price;
          _qtyController.text =
              buyQty.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
        }
      } else {
        // Sell Market / Sell Limit: ô chính nhập % số dư coin hiện có.
        final sellQty = available * percent;
        _qtyController.text =
            sellQty.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
      }
    });
  }

  void _switchSide(SellCoinProvider viewModel, TradeSide nextSide) {
    if (viewModel.side == nextSide) return;
    setState(() {
      _selectedPercent = null;
      _qtyController.clear();
    });
    viewModel.setSide(nextSide, coinSymbol: widget.coin.symbol);
  }

  Future<void> _onSubmitPressed(SellCoinProvider viewModel) async {
    context.unfocus();

    // Nếu chạy trong cây ứng dụng đầy đủ có AuthProvider, bắt buộc đăng nhập OIDC trước khi giao dịch.
    final auth = Provider.of<AuthProvider?>(context, listen: false);
    if (auth != null && !auth.isAuthenticated) {
      final goLogin = await context.confirm(
        title: 'Cần đăng nhập tài khoản',
        message:
            'Giao dịch Binance Spot Testnet đi qua NeonCoin Server và yêu cầu đăng nhập OIDC (Keycloak).',
        confirmLabel: 'Mở trang Tài khoản',
      );
      if (goLogin && mounted) {
        await context.push(AppRoutes.account);
        if (mounted && auth.isAuthenticated) {
          await viewModel.loadBalance(widget.coin.symbol);
        }
      }
      return;
    }

    final symbol = widget.coin.symbol.toUpperCase();
    final isBuy = viewModel.side == TradeSide.buy;
    final isMarketBuy = isBuy && viewModel.orderType == SellOrderType.market;
    final rawInput = _qtyController.text.trim();
    final parsedInput =
        double.tryParse(rawInput.replaceAll(',', '.')) ?? 0;

    final actionVerb = isBuy ? 'Mua' : 'Bán';
    final summaryLine = isMarketBuy
        ? 'Chi ${Formatters.usd(parsedInput)} mua $symbol (MARKET)'
        : '$actionVerb $rawInput $symbol (${viewModel.orderType.apiValue})';

    final confirmed = await context.confirm(
      title: 'Xác nhận ${actionVerb.toLowerCase()} $symbol',
      message: '$summaryLine\nMôi trường: Binance Spot Testnet',
      confirmLabel: 'Xác nhận ${actionVerb.toLowerCase()}',
      isDestructive: !isBuy,
    );
    if (!confirmed || !mounted) return;

    final ok = await viewModel.submitOrder(
      coin: widget.coin,
      primaryAmountText: _qtyController.text,
      limitPriceText: _priceController.text,
    );
    if (!mounted) return;
    if (!ok) {
      context.showFailure(viewModel.failure);
      viewModel.clearFailure();
      return;
    }
    final order = viewModel.lastOrder;
    final displayId = order?.exchangeOrderId?.toString() ?? order?.id ?? '';
    context.showSuccess(
      'Đặt lệnh ${actionVerb.toLowerCase()} thành công (#$displayId) — ${order?.status ?? ''}',
    );
    context.pop(order);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SellCoinProvider>();
    final auth = Provider.of<AuthProvider?>(context);
    final symbol = widget.coin.symbol.toUpperCase();
    final isBuy = viewModel.side == TradeSide.buy;
    final isMarketBuy = isBuy && viewModel.orderType == SellOrderType.market;

    final inputVal =
        double.tryParse(_qtyController.text.replaceAll(',', '.')) ?? 0;
    final limitPrice =
        double.tryParse(_priceController.text.replaceAll(',', '.'));

    final unitPrice = viewModel.orderType == SellOrderType.limit
        ? (limitPrice ?? 0.0)
        : (widget.coin.currentPrice ?? 0.0);

    final grossUsdt = isMarketBuy
        ? inputVal
        : viewModel.estimateUsdt(
            quantity: inputVal,
            coin: widget.coin,
            limitPrice: limitPrice,
          );
    final feeUsdt = grossUsdt * _feeRate;

    final String estimatedReceiveText;
    if (isBuy) {
      final grossCoin = unitPrice > 0
          ? (isMarketBuy ? (inputVal / unitPrice) : inputVal)
          : 0.0;
      final netCoin = (grossCoin * (1 - _feeRate)).clamp(0.0, double.infinity);
      estimatedReceiveText = '${_formatCoinQty(netCoin)} $symbol';
    } else {
      final netUsdt = (grossUsdt - feeUsdt).clamp(0.0, double.infinity);
      estimatedReceiveText = Formatters.usd(netUsdt);
    }

    final balanceAsset = viewModel.balanceAssetFor(symbol);
    final inputLabel = isMarketBuy
        ? 'Số tiền mua'
        : (isBuy ? 'Số lượng mua' : 'Số lượng bán');

    return Theme(
      data: Theme.of(context).copyWith(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _TradePalette.background,
      ),
      child: Scaffold(
        backgroundColor: _TradePalette.background,
        appBar: _buildHeader(context, symbol),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (auth != null && !auth.isAuthenticated) ...[
                  _AuthNoticeBanner(
                    onTapLogin: () => context.push(AppRoutes.account),
                  ),
                  const SizedBox(height: 14),
                ],
                if (viewModel.reconcileRequired) ...[
                  _ReconcileWarningBanner(
                    onOpenOrders: () => context.push(AppRoutes.orders),
                  ),
                  const SizedBox(height: 14),
                ],

                // 1. Thanh chuyển Mua / Bán song phương.
                _BuySellSwitcher(
                  selectedSide: viewModel.side,
                  onBuyTap: () => _switchSide(viewModel, TradeSide.buy),
                  onSellTap: () => _switchSide(viewModel, TradeSide.sell),
                ),
                const SizedBox(height: 20),

                // 2. Thanh tab gạch chân chọn Loại lệnh (Market / Limit).
                _OrderTypeTabs(
                  selected: viewModel.orderType,
                  onChanged: (nextType) {
                    setState(() => _selectedPercent = null);
                    viewModel.setOrderType(nextType);
                  },
                ),
                const SizedBox(height: 20),

                // 3. Ô nhập giá đặt (chỉ hiển thị khi chọn lệnh Limit).
                if (viewModel.orderType == SellOrderType.limit) ...[
                  _LimitPriceInputCard(
                    label: isBuy ? 'Giá đặt mua' : 'Giá đặt bán',
                    controller: _priceController,
                    focusNode: _priceFocus,
                    onChanged: (_) {
                      viewModel.invalidateDraftKey();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 18),
                ],

                // 4. Dòng "Số dư khả dụng" (`USDT` khi Mua, `BTC` khi Bán) + nút "Tối đa".
                _BalanceHeaderRow(
                  symbol: balanceAsset,
                  balanceText: _formatBalance(viewModel.availableBalance),
                  isLoading: viewModel.loadingBalance,
                  onMaxTap: () => _applyPercent(1.0, viewModel, limitPrice),
                ),
                const SizedBox(height: 8),

                // 5. Hộp nhập lượng giao dịch.
                _QuantityInputCard(
                  label: inputLabel,
                  controller: _qtyController,
                  focusNode: _qtyFocus,
                  symbol: isMarketBuy ? 'USDT' : symbol,
                  imageUrl: isMarketBuy ? null : widget.coin.image,
                  onChanged: (_) {
                    if (_selectedPercent != null) {
                      _selectedPercent = null;
                    }
                    viewModel.invalidateDraftKey();
                    setState(() {});
                  },
                ),
                const SizedBox(height: 12),

                // 6. Thanh 4 nút pill chọn nhanh phần trăm (25% · 50% · 75% · 100%) trên 1 hàng.
                _PercentagePillBar(
                  selectedPercent: _selectedPercent,
                  onSelect: (pct) => _applyPercent(pct, viewModel, limitPrice),
                ),
                const SizedBox(height: 22),

                // 7. Thẻ chi tiết đơn: Giá ước tính, Phí 0.1%, Ước tính nhận về.
                _OrderSummaryCard(
                  symbol: symbol,
                  unitPrice: unitPrice,
                  feeUsdt: feeUsdt,
                  receiveValueText: estimatedReceiveText,
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: _StickyTradeCta(
          side: viewModel.side,
          symbol: symbol,
          isLoading: viewModel.isBusy,
          onPressed: () => _onSubmitPressed(viewModel),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildHeader(BuildContext context, String symbol) {
    return AppBar(
      backgroundColor: _TradePalette.background,
      foregroundColor: _TradePalette.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleSpacing: 0,
      shape: const Border(
        bottom: BorderSide(color: _TradePalette.border, width: 1),
      ),
      leading: IconButton(
        tooltip: 'Quay lại',
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 20,
          color: _TradePalette.textPrimary,
        ),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Row(
          children: [
            CoinLogo(
              imageUrl: widget.coin.image,
              symbol: widget.coin.symbol,
              size: 24,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '$symbol/USDT',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _TradePalette.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _TradePalette.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _TradePalette.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: _TradePalette.cyanAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    Formatters.usd(widget.coin.currentPrice),
                    style: const TextStyle(
                      color: _TradePalette.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontFeatures: _TradePalette.tabular,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthNoticeBanner extends StatelessWidget {
  const _AuthNoticeBanner({required this.onTapLogin});

  final VoidCallback onTapLogin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _TradePalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _TradePalette.cyanAccent.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: _TradePalette.cyanAccent,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Đăng nhập Keycloak để tải Ví Demo & gửi lệnh Testnet.',
              style: TextStyle(
                color: _TradePalette.textPrimary,
                fontSize: 12.5,
              ),
            ),
          ),
          TextButton(
            onPressed: onTapLogin,
            child: const Text('Đăng nhập'),
          ),
        ],
      ),
    );
  }
}

class _ReconcileWarningBanner extends StatelessWidget {
  const _ReconcileWarningBanner({required this.onOpenOrders});

  final VoidCallback onOpenOrders;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _TradePalette.warningAmber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _TradePalette.warningAmber.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lệnh trước bị quá hạn phản hồi (UNKNOWN). Hãy đối chiếu trong Lịch sử lệnh hoặc gửi lại để server kiểm tra an toàn, không tạo lệnh trùng.',
            style: TextStyle(
              color: _TradePalette.textPrimary,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onOpenOrders,
              child: const Text('Đối chiếu Lịch sử lệnh'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BuySellSwitcher extends StatelessWidget {
  const _BuySellSwitcher({
    required this.selectedSide,
    required this.onBuyTap,
    required this.onSellTap,
  });

  final TradeSide selectedSide;
  final VoidCallback onBuyTap;
  final VoidCallback onSellTap;

  @override
  Widget build(BuildContext context) {
    final isBuy = selectedSide == TradeSide.buy;
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _TradePalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _TradePalette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SwitcherButton(
              label: 'Mua',
              isActive: isBuy,
              activeColor: _TradePalette.buyGreen,
              onTap: onBuyTap,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SwitcherButton(
              label: 'Bán',
              isActive: !isBuy,
              activeColor: _TradePalette.sellRed,
              onTap: onSellTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitcherButton extends StatelessWidget {
  const _SwitcherButton({
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (isActive) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: activeColor,
          borderRadius: BorderRadius.circular(9),
          boxShadow: [
            BoxShadow(
              color: activeColor.withValues(alpha: 0.28),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _TradePalette.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderTypeTabs extends StatelessWidget {
  const _OrderTypeTabs({
    required this.selected,
    required this.onChanged,
  });

  final SellOrderType selected;
  final ValueChanged<SellOrderType> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: _TradePalette.border, width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _OrderTypeTabItem(
              label: 'Giá thị trường (Market)',
              isSelected: selected == SellOrderType.market,
              onTap: () => onChanged(SellOrderType.market),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _OrderTypeTabItem(
              label: 'Đặt giá (Limit)',
              isSelected: selected == SellOrderType.limit,
              onTap: () => onChanged(SellOrderType.limit),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderTypeTabItem extends StatelessWidget {
  const _OrderTypeTabItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor =
        isSelected ? _TradePalette.cyanAccent : _TradePalette.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 2.5,
            width: double.infinity,
            decoration: BoxDecoration(
              color:
                  isSelected ? _TradePalette.cyanAccent : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitPriceInputCard extends StatelessWidget {
  const _LimitPriceInputCard({
    required this.label,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final isFocused = focusNode.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: _TradePalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isFocused ? _TradePalette.cyanAccent : _TradePalette.border,
          width: isFocused ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: _TradePalette.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  onChanged: onChanged,
                  cursorColor: _TradePalette.cyanAccent,
                  style: const TextStyle(
                    color: _TradePalette.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    fontFeatures: _TradePalette.tabular,
                  ),
                  decoration: const InputDecoration.collapsed(
                    hintText: '0.00',
                    hintStyle: TextStyle(
                      color: _TradePalette.textMuted,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      fontFeatures: _TradePalette.tabular,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _TradePalette.badgeFill,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _TradePalette.badgeBorder),
                ),
                child: const Text(
                  'USDT',
                  style: TextStyle(
                    color: _TradePalette.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceHeaderRow extends StatelessWidget {
  const _BalanceHeaderRow({
    required this.symbol,
    required this.balanceText,
    required this.isLoading,
    required this.onMaxTap,
  });

  final String symbol;
  final String balanceText;
  final bool isLoading;
  final VoidCallback onMaxTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          if (isLoading)
            const SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _TradePalette.cyanAccent,
              ),
            )
          else
            Text.rich(
              TextSpan(
                text: 'Số dư khả dụng: ',
                style: const TextStyle(
                  color: _TradePalette.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                children: [
                  TextSpan(
                    text: '$balanceText $symbol',
                    style: const TextStyle(
                      color: _TradePalette.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: _TradePalette.tabular,
                    ),
                  ),
                ],
              ),
            ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onMaxTap,
              borderRadius: BorderRadius.circular(6),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  'Tối đa',
                  style: TextStyle(
                    color: _TradePalette.cyanAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityInputCard extends StatelessWidget {
  const _QuantityInputCard({
    required this.label,
    required this.controller,
    required this.focusNode,
    required this.symbol,
    this.imageUrl,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String symbol;
  final String? imageUrl;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final isFocused = focusNode.hasFocus;
    return GestureDetector(
      onTap: focusNode.requestFocus,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: _TradePalette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isFocused ? _TradePalette.cyanAccent : _TradePalette.border,
            width: isFocused ? 1.4 : 1.0,
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: _TradePalette.cyanAccent.withValues(alpha: 0.12),
                    blurRadius: 14,
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: _TradePalette.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    onChanged: onChanged,
                    cursorColor: _TradePalette.cyanAccent,
                    style: const TextStyle(
                      color: _TradePalette.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                      fontFeatures: _TradePalette.tabular,
                    ),
                    decoration: const InputDecoration.collapsed(
                      hintText: '0',
                      hintStyle: TextStyle(
                        color: _TradePalette.textMuted,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        fontFeatures: _TradePalette.tabular,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _TradePalette.badgeFill,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: _TradePalette.badgeBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (imageUrl != null && imageUrl!.isNotEmpty) ...[
                        CoinLogo(imageUrl: imageUrl!, symbol: symbol, size: 18),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        symbol,
                        style: const TextStyle(
                          color: _TradePalette.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PercentagePillBar extends StatelessWidget {
  const _PercentagePillBar({
    required this.selectedPercent,
    required this.onSelect,
  });

  final double? selectedPercent;
  final ValueChanged<double> onSelect;

  static const List<double> _steps = [0.25, 0.5, 0.75, 1.0];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _steps.length; i++) ...[
          Expanded(
            child: _PercentagePill(
              label: '${(_steps[i] * 100).toInt()}%',
              isSelected: selectedPercent == _steps[i],
              onTap: () => onSelect(_steps[i]),
            ),
          ),
          if (i < _steps.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _PercentagePill extends StatelessWidget {
  const _PercentagePill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(18);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isSelected
            ? _TradePalette.cyanAccent.withValues(alpha: 0.16)
            : _TradePalette.pillFill,
        borderRadius: borderRadius,
        border: Border.all(
          color: isSelected ? _TradePalette.cyanAccent : _TradePalette.border,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: SizedBox(
            height: 36,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: isSelected
                          ? _TradePalette.cyanAccent
                          : _TradePalette.textPrimary,
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      fontFeatures: _TradePalette.tabular,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({
    required this.symbol,
    required this.unitPrice,
    required this.feeUsdt,
    required this.receiveValueText,
  });

  final String symbol;
  final double unitPrice;
  final double feeUsdt;
  final String receiveValueText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _TradePalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _TradePalette.border),
      ),
      child: Column(
        children: [
          _SummaryRow(
            label: 'Giá ước tính',
            value: '1 $symbol ≈ ${Formatters.usd(unitPrice)}',
          ),
          const SizedBox(height: 12),
          _SummaryRow(
            label: 'Phí giao dịch (0.1%)',
            value: Formatters.usd(feeUsdt),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(
              height: 1,
              thickness: 1,
              color: _TradePalette.border,
            ),
          ),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Ước tính nhận về',
                  style: TextStyle(
                    color: _TradePalette.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    receiveValueText,
                    style: const TextStyle(
                      color: _TradePalette.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      fontFeatures: _TradePalette.tabular,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: _TradePalette.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: const TextStyle(
                color: _TradePalette.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                fontFeatures: _TradePalette.tabular,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StickyTradeCta extends StatelessWidget {
  const _StickyTradeCta({
    required this.side,
    required this.symbol,
    required this.isLoading,
    required this.onPressed,
  });

  final TradeSide side;
  final String symbol;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isBuy = side == TradeSide.buy;
    final ctaColor = isBuy ? _TradePalette.buyGreen : _TradePalette.sellRed;
    final label = isBuy ? 'Mua $symbol' : 'Bán $symbol';

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: _TradePalette.background,
        border: Border(
          top: BorderSide(color: _TradePalette.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: ctaColor.withValues(alpha: 0.30),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: isLoading ? null : onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ctaColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: ctaColor.withValues(alpha: 0.5),
                  elevation: 0,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
                child: isLoading
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Text(label),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

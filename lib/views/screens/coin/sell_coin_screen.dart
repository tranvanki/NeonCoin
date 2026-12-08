import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/extensions/context_x.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/model/crypto/coin_market.dart';
import '../../../data/repository/binance_trade_repository.dart';
import '../../../providers/sell_coin_provider.dart';
import '../../widgets/coin_logo.dart';

/// Bảng màu Elevated Dark Slate chuyên biệt cho màn hình Đặt lệnh giao dịch.
class _TradePalette {
  const _TradePalette._();

  static const Color background = Color(0xFF0F141F);
  static const Color surface = Color(0xFF182030);
  static const Color border = Color(0xFF263147);
  static const Color pillFill = Color(0xFF1E283D);
  static const Color badgeFill = Color(0xFF222D42);
  static const Color badgeBorder = Color(0xFF31405C);
  static const Color cyanAccent = Color(0xFF00D2FF);
  static const Color sellRed = Color(0xFFF6465D);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];
}

/// Màn hình đặt lệnh Bán coin sang USDT qua Binance API (phong cách Fintech hiện đại).
class SellCoinScreen extends StatefulWidget {
  const SellCoinScreen({super.key, required this.coin});
  final CoinMarketModel coin;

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
      if (mounted) {
        context.read<SellCoinProvider>().loadBalance(widget.coin.symbol);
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

  /// Định dạng số dư coin gọn gàng (ví dụ `0.0` khi bằng 0, tối đa 6 chữ số thập phân).
  String _formatBalance(double balance) {
    if (balance <= 0) return '0.0';
    return balance.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// Điền nhanh số lượng theo % số dư khả dụng (25%, 50%, 75%, 100% / Tối đa).
  void _applyPercent(double percent, double available) {
    setState(() {
      _selectedPercent = percent;
      if (available > 0) {
        final amount = available * percent;
        _qtyController.text =
            amount.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
      }
    });
  }

  /// Hiện hộp thoại xác nhận chống bấm nhầm -> gọi API đặt lệnh bán.
  Future<void> _onSellPressed(SellCoinProvider viewModel) async {
    context.unfocus();
    final symbol = widget.coin.symbol.toUpperCase();
    final qty = double.tryParse(_qtyController.text.replaceAll(',', '.')) ?? 0;
    final limitPrice =
        double.tryParse(_priceController.text.replaceAll(',', '.'));
    final grossUsdt = viewModel.estimateUsdt(
      quantity: qty,
      coin: widget.coin,
      limitPrice: limitPrice,
    );
    final netUsdt = (grossUsdt * (1 - _feeRate)).clamp(0.0, double.infinity);

    final confirmed = await context.confirm(
      title: 'Xác nhận bán $symbol',
      message:
          'Bán ${_qtyController.text.trim()} $symbol (${viewModel.orderType.apiValue})\n'
          'Ước tính nhận về: ${Formatters.usd(netUsdt)}',
      confirmLabel: 'Xác nhận bán',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final ok = await viewModel.submitSell(
      coin: widget.coin,
      quantityText: _qtyController.text,
      limitPriceText: _priceController.text,
      isTestOrder: false,
    );
    if (!mounted) return;
    if (!ok) {
      context.showFailure(viewModel.failure);
      viewModel.clearFailure();
      return;
    }
    final order = viewModel.lastOrder;
    context.showSuccess(
      'Đặt lệnh bán thành công (#${order?.orderId ?? ''}) — ${order?.status ?? ''}',
    );
    context.pop(order);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SellCoinProvider>();
    final symbol = widget.coin.symbol.toUpperCase();
    final qty = double.tryParse(_qtyController.text.replaceAll(',', '.')) ?? 0;
    final limitPrice =
        double.tryParse(_priceController.text.replaceAll(',', '.'));

    final unitPrice = viewModel.orderType == SellOrderType.limit
        ? (limitPrice ?? 0.0)
        : (widget.coin.currentPrice ?? 0.0);
    final grossUsdt = viewModel.estimateUsdt(
      quantity: qty,
      coin: widget.coin,
      limitPrice: limitPrice,
    );
    final feeUsdt = grossUsdt * _feeRate;
    final netUsdt = (grossUsdt - feeUsdt).clamp(0.0, double.infinity);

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
                // 1. Thanh chuyển Mua / Bán (Bán đang chọn nổi bật màu đỏ coral).
                _BuySellSwitcher(
                  onBuyTap: () {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'Chế độ Mua $symbol/USDT sẽ sớm ra mắt.',
                          ),
                        ),
                      );
                  },
                ),
                const SizedBox(height: 20),

                // 2. Thanh tab gạch chân chọn Loại lệnh (Market / Limit).
                _OrderTypeTabs(
                  selected: viewModel.orderType,
                  onChanged: viewModel.setOrderType,
                ),
                const SizedBox(height: 20),

                // 3. Ô nhập giá đặt (chỉ hiển thị khi chọn lệnh Limit).
                if (viewModel.orderType == SellOrderType.limit) ...[
                  _LimitPriceInputCard(
                    controller: _priceController,
                    focusNode: _priceFocus,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 18),
                ],

                // 4. Dòng "Số dư khả dụng" tách riêng phía trên bên phải + nút "Tối đa".
                _BalanceHeaderRow(
                  symbol: symbol,
                  balanceText: _formatBalance(viewModel.availableBalance),
                  isLoading: viewModel.loadingBalance,
                  onMaxTap: () =>
                      _applyPercent(1.0, viewModel.availableBalance),
                ),
                const SizedBox(height: 8),

                // 5. Hộp nhập "Số lượng bán" cỡ lớn kèm huy hiệu ticker bên phải.
                _QuantityInputCard(
                  controller: _qtyController,
                  focusNode: _qtyFocus,
                  symbol: symbol,
                  imageUrl: widget.coin.image,
                  onChanged: (_) {
                    if (_selectedPercent != null) {
                      _selectedPercent = null;
                    }
                    setState(() {});
                  },
                ),
                const SizedBox(height: 12),

                // 6. Thanh 4 nút pill chọn nhanh phần trăm (25% · 50% · 75% · 100%) trên 1 hàng.
                _PercentagePillBar(
                  selectedPercent: _selectedPercent,
                  onSelect: (pct) =>
                      _applyPercent(pct, viewModel.availableBalance),
                ),
                const SizedBox(height: 22),

                // 7. Thẻ chi tiết đơn bán: Giá ước tính, Phí 0.1%, Ước tính nhận về.
                _OrderSummaryCard(
                  symbol: symbol,
                  unitPrice: unitPrice,
                  feeUsdt: feeUsdt,
                  netUsdt: netUsdt,
                ),
              ],
            ),
          ),
        ),
        // 8. Nút CTA "Bán BTC" ghim vùng ngón cái dưới đáy kèm đổ bóng đỏ tinh tế.
        bottomNavigationBar: _StickySellCta(
          symbol: symbol,
          isLoading: viewModel.isBusy,
          onPressed: () => _onSellPressed(viewModel),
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
            // Huy hiệu giá trực tiếp ngay trên thanh tiêu đề để tiết kiệm chiều dọc.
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

/// Thanh chuyển đổi Mua / Bán ở đầu màn hình (Bán đang active màu đỏ #F6465D).
class _BuySellSwitcher extends StatelessWidget {
  const _BuySellSwitcher({required this.onBuyTap});

  final VoidCallback onBuyTap;

  @override
  Widget build(BuildContext context) {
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
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onBuyTap,
                borderRadius: BorderRadius.circular(9),
                child: const Center(
                  child: Text(
                    'Mua',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _TradePalette.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _TradePalette.sellRed,
                borderRadius: BorderRadius.circular(9),
                boxShadow: [
                  BoxShadow(
                    color: _TradePalette.sellRed.withValues(alpha: 0.28),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'Bán',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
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

/// Thanh chọn Loại lệnh kiểu gạch chân hiện đại (thay cho SegmentedButton có dấu tick).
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

/// Thẻ nhập giá đặt khi chọn chế độ Limit.
class _LimitPriceInputCard extends StatelessWidget {
  const _LimitPriceInputCard({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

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
          const Text(
            'Giá đặt bán',
            style: TextStyle(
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

/// Dòng "Số dư khả dụng: 0.0 BTC" căn phải phía trên ô nhập, kèm nút "Tối đa".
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

/// Hộp nhập "Số lượng bán" cỡ lớn với nhãn góc trên trái và huy hiệu ticker bên phải.
class _QuantityInputCard extends StatelessWidget {
  const _QuantityInputCard({
    required this.controller,
    required this.focusNode,
    required this.symbol,
    required this.imageUrl,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String symbol;
  final String imageUrl;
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
            const Text(
              'Số lượng bán',
              style: TextStyle(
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
                      CoinLogo(imageUrl: imageUrl, symbol: symbol, size: 18),
                      const SizedBox(width: 6),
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

/// Thanh pill chọn nhanh 25% · 50% · 75% · 100% trên một hàng ngang (cao 36px, nền #1E283D).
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

/// Thẻ tóm tắt chi tiết lệnh bán: Giá ước tính, Phí giao dịch (0.1%), Ước tính nhận về.
class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({
    required this.symbol,
    required this.unitPrice,
    required this.feeUsdt,
    required this.netUsdt,
  });

  final String symbol;
  final double unitPrice;
  final double feeUsdt;
  final double netUsdt;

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
                    Formatters.usd(netUsdt),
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

/// Nút CTA "Bán BTC" ghim cố định ở đáy màn hình kèm hiệu ứng đổ bóng coral-red.
class _StickySellCta extends StatelessWidget {
  const _StickySellCta({
    required this.symbol,
    required this.isLoading,
    required this.onPressed,
  });

  final String symbol;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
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
                  color: _TradePalette.sellRed.withValues(alpha: 0.30),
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
                  backgroundColor: _TradePalette.sellRed,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      _TradePalette.sellRed.withValues(alpha: 0.5),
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
                    : Text('Bán $symbol'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

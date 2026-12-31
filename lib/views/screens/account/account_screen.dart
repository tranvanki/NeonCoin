import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/utils/extensions/context_x.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/model/trade/wallet_balance.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/base_view_model.dart';
import '../../../providers/wallet_provider.dart';

/// Màn hình Tài khoản OIDC (Keycloak Local) + Ví Demo (Binance Spot Testnet) + Lịch sử Lệnh.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      if (auth.isAuthenticated) {
        context.read<WalletProvider>().loadDashboard();
      }
    });
  }

  Future<void> _handleSignIn(AuthProvider auth) async {
    final ok = await auth.signIn();
    if (!mounted) return;
    if (!ok) {
      final err = auth.failure;
      if (err != null && !err.isCancelled) {
        context.showFailure(err);
      }
      auth.clearFailure();
      return;
    }
    context.showSuccess('Đăng nhập thành công & đã đồng bộ Watchlist.');
    await context.read<WalletProvider>().loadDashboard();
  }

  Future<void> _handleLogout(AuthProvider auth) async {
    final confirmed = await context.confirm(
      title: 'Đăng xuất tài khoản',
      message:
          'Xoá token bảo mật và dữ liệu tạm của tài khoản trên máy (vẫn giữ lịch sử tìm kiếm và cài đặt ứng dụng)?',
      confirmLabel: 'Đăng xuất',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await auth.logout();
    if (mounted) {
      context.showSuccess('Đã đăng xuất và xoá token tài khoản.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final wallet = context.watch<WalletProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.neonAqua : AppColors.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài khoản & Ví Demo'),
        actions: [
          if (auth.isAuthenticated) //check user da login hop le
            IconButton(
              tooltip: 'Làm mới Ví Demo',
              onPressed: wallet.loadDashboard,
              //wallet.isLoading ? null : wallet.loadDashboard,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: !auth.isAuthenticated //neu chua xac thuc -> lam khach
            ? _GuestSignInView(
                isBusy: auth.isBusy,
                accent: accent,
                onSignIn: () => _handleSignIn(auth),
              )
            : RefreshIndicator(
                onRefresh: wallet.loadDashboard,
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  children: [
                    _ProfileCard(
                      username: auth.user?.displayName ?? 'Trader',
                      email: auth.user?.email,
                      subject: auth.user?.subject ?? '',
                      role: auth.user?.role ?? 'trader',
                      onLogout: () => _handleLogout(auth),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _DemoWalletCard(//Ui demo 
                      wallet: wallet,
                      onOpenOrders: () => context.push(AppRoutes.orders),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _GuestSignInView extends StatelessWidget {
  const _GuestSignInView({
    required this.isBusy,
    required this.accent,
    required this.onSignIn,
  });

  final bool isBusy;
  final Color accent;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: accent.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.shield_outlined, color: accent, size: 28),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Đăng nhập OIDC + PKCE',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Xác thực qua Keycloak Local (realm: neoncoin-local, client: neoncoin-mobile). '
                'Không lưu mật khẩu hay Binance API key trên điện thoại. '
                'Sau khi đăng nhập, bạn có thể đồng bộ Watchlist, xem Ví Demo và đặt lệnh Binance Spot Testnet.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: isBusy ? null : onSignIn,
                  icon: isBusy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login_rounded),
                  label: const Text('Đăng nhập với Keycloak'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.username,
    this.email,
    required this.subject,
    required this.role,
    required this.onLogout,
  });

  final String username;
  final String? email;
  final String subject;
  final String role;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(child: Icon(Icons.person_rounded)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        username,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (email != null && email!.isNotEmpty)
                        Text(email!, style: theme.textTheme.bodySmall),
                      Text(
                        'Role: $role · Sub: ${subject.length > 12 ? '${subject.substring(0, 12)}...' : subject}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Đăng xuất'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DemoWalletCard extends StatelessWidget {
  const _DemoWalletCard({
    required this.wallet,
    required this.onOpenOrders,
  });

  final WalletProvider wallet;
  final VoidCallback onOpenOrders;

  String _fmtQty(double v) {
    if (v <= 0) return '0';
    return v.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.neonAqua : AppColors.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.account_balance_wallet_rounded, color: accent),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Ví Demo (Binance Spot Testnet)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'TESTNET',
                    style: TextStyle(
                      color: accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Tổng tài sản ước tính (theo giá CoinGecko)',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              Formatters.usd(wallet.totalEstimatedUsd),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onOpenOrders,
                icon: const Icon(Icons.receipt_long_rounded, size: 18),
                label: Text(
                  'Xem Lịch sử lệnh & Đối chiếu (${wallet.orders.length})',
                ),
              ),
            ),
            const Divider(height: 24),
            if (wallet.state == ViewState.loading && wallet.balances.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (wallet.state == ViewState.error && wallet.balances.isEmpty)
              Text(
                wallet.failure?.message ??
                    'Không tải được số dư Ví Demo. Hãy kiểm tra NeonCoin Server (:3000).',
                style: TextStyle(color: theme.colorScheme.error),
              )
            else
              for (final WalletBalance b in wallet.balances)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.asset,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (b.locked > 0)
                              Text(
                                'Đang khóa: ${_fmtQty(b.locked)}',
                                style: theme.textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _fmtQty(b.free),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            Formatters.usd(wallet.usdValueOf(b)),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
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

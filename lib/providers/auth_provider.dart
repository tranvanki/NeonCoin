import 'dart:async';

import '../core/config/app_constants.dart';
import '../core/storage/local_storage.dart';
import '../core/storage/token_storage.dart';
import '../data/model/auth/user_profile.dart';
import '../data/repository/auth_repository.dart';
import '../services/analytics_service.dart';
import '../services/crash_service.dart';
import 'base_view_model.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Nguồn sự thật toàn app về phiên đăng nhập OIDC (Keycloak `neoncoin-local`).
class AuthProvider extends BaseViewModel {
  AuthProvider({
    required AuthRepository authRepository,
    required TokenStorage tokenStorage,
    required LocalStorage localStorage,
    required AnalyticsService analytics,
    required CrashService crash,
    this.onAuthenticatedSync,
    this.onLogoutCleanup,
  })  : _auth = authRepository,
        _tokens = tokenStorage,
        _storage = localStorage,
        _analytics = analytics,
        _crash = crash;

  final AuthRepository _auth;
  final TokenStorage _tokens;
  final LocalStorage _storage;
  final AnalyticsService _analytics;
  final CrashService _crash;

  /// Callback gộp watchlist ngay sau khi đăng nhập hoặc khôi phục phiên thành công.
  Future<void> Function()? onAuthenticatedSync;

  /// Callback dọn sạch state tài khoản ở các provider liên quan (watchlist, ví, lịch sử lệnh).
  Future<void> Function()? onLogoutCleanup;

  AuthStatus _status = AuthStatus.unknown;
  UserProfile? _user;

  AuthStatus get status => _status;
  UserProfile? get user => _user;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  /// Cài đặt cục bộ trên máy phải được GIỮ LẠI khi đăng xuất (theo đúng đặc tả:
  /// recent searches/views và cài đặt giao diện còn local, chỉ xóa cache riêng tài khoản).
  static const Set<String> _deviceScopedKeys = {
    AppConstants.kOnboardingSeen,
    AppConstants.kLocale,
    AppConstants.kThemeMode,
    AppConstants.kDeviceId,
    AppConstants.kRecentViewedCoins,
    AppConstants.kRecentSearch,
    AppConstants.kRemoteConfigCache,
    AppConstants.kNotificationBadge,
  };

  /// Khôi phục phiên lúc bootstrap; không chặn app nếu NeonCoin Server đang tắt.
  Future<void> restoreSession() async {
    final token = await _tokens.load();
    if (token == null || (!token.isValid && !token.canRefresh)) {
      _setUnauthenticated();
      return;
    }

    if (!token.isValid && token.canRefresh) {
      final refreshed = await _auth.refreshSession();
      if (!refreshed) {
        await _tokens.clear();
        _setUnauthenticated();
        return;
      }
    }

    final meResult = await _auth.getMe();
    await meResult.fold(
      onOk: (profile) async {
        _setAuthenticated(profile);
        await onAuthenticatedSync?.call();
      },
      onErr: (err) async {
        if (err.isUnauthorized) {
          await _tokens.clear();
          _setUnauthenticated();
        } else {
          // Server tạm tắt: giữ danh tính từ id_token để không ép người dùng đăng nhập lại,
          // các màn hình giá CoinGecko vẫn hoạt động độc lập.
          final fallback = _auth.cachedProfileFromIdToken();
          if (fallback != null) {
            _setAuthenticated(fallback);
          } else {
            _setUnauthenticated();
          }
        }
      },
    );
  }

  /// Đăng nhập qua Keycloak OIDC + PKCE, sau đó tự động gộp Watchlist lên server.
  Future<bool> signIn() async {
    UserProfile? signedInProfile;
    final ok = await runAction<UserProfile>(
      _auth.signIn,
      onData: (profile) => signedInProfile = profile,
    );
    if (!ok || signedInProfile == null) return false;

    _setAuthenticated(signedInProfile!);
    unawaited(
      _analytics.logEvent('oidc_login_success', parameters: {'idp': 'keycloak'}),
    );
    await onAuthenticatedSync?.call();
    return true;
  }

  /// Làm mới thông tin `/api/v1/me`.
  Future<void> refreshProfile() async {
    if (!isAuthenticated) return;
    final res = await _auth.getMe();
    res.fold(
      onOk: (profile) {
        _user = profile;
        safeNotify();
      },
      onErr: (err) {
        if (err.isUnauthorized) onSessionExpired();
      },
    );
  }

  /// Đăng xuất: xoá token trong `flutter_secure_storage`, xoá cache tài khoản,
  /// nhưng giữ nguyên recent searches/views và cài đặt giao diện của máy.
  Future<void> logout() async {
    await _auth.signOut();
    await _storage.clearUserScoped(_deviceScopedKeys);
    await _storage.clearWatchlist();
    await onLogoutCleanup?.call();
    _setUnauthenticated();
    unawaited(_analytics.setUserId(null));
    unawaited(_crash.setUserIdentifier(null));
  }

  /// Được gọi bởi [AuthInterceptor] khi refresh token hết hạn hoặc bị thu hồi.
  void onSessionExpired() {
    if (_status == AuthStatus.unauthenticated) return;
    unawaited(_tokens.clear());
    unawaited(_storage.clearWatchlist());
    unawaited(onLogoutCleanup?.call());
    _setUnauthenticated();
  }

  void _setAuthenticated(UserProfile profile) {
    _user = profile;
    _status = AuthStatus.authenticated;
    unawaited(_analytics.setUserId(profile.id));
    unawaited(_crash.setUserIdentifier(profile.id));
    safeNotify();
  }

  void _setUnauthenticated() {
    _user = null;
    _status = AuthStatus.unauthenticated;
    safeNotify();
  }
}

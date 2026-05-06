import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/token_store.dart';

class AuthProvider extends ChangeNotifier {
  UserModel? _user;
  bool       _loading = false;
  String?    _error;
  String?    _refreshToken;

  UserModel? get user         => _user;
  bool       get loading      => _loading;
  String?    get error        => _error;
  bool       get isLoggedIn   => _user != null;
  bool       get isActivated  => _user?.isActivated ?? false;
  bool       get isSellerMode => _user?.isSellerMode ?? false;

  void _begin()            { _loading = true;  _error = null; notifyListeners(); }
  void _done()             { _loading = false;               notifyListeners(); }
  void _fail(String msg)   { _loading = false; _error = msg; notifyListeners(); }

  // ── register ─────────────────────────────────────────────────────────────
  Future<bool> register({
    required String username,
    required String email,
    required String password,
    String? password2,
    String? phone,
    String  role = 'BUYER',
  }) async {
    _begin();
    try {
      final result  = await AuthService.register(
        username:  username,
        email:     email,
        password:  password,
        password2: password2,
        phone:     phone,
        role:      role,
      );
      _user         = result.user;
      _refreshToken = result.refresh;
      _done();
      return true;
    } catch (e) {
      _fail(e.toString().replaceFirst('Exception: ', ''));
      return false;
    }
  }

  // ── login ─────────────────────────────────────────────────────────────────
  // Backend expects username + password
  Future<bool> login({
    required String username,
    required String password,
  }) async {
    _begin();
    try {
      final result  = await AuthService.login(username: username, password: password);
      _user         = result.user;
      _refreshToken = result.refresh;
      _done();
      return true;
    } catch (e) {
      _fail(e.toString().replaceFirst('Exception: ', ''));
      return false;
    }
  }

  // ── restore session on app start ──────────────────────────────────────────
  // Access lives only in memory, so on cold start we exchange the saved
  // refresh token for a fresh access before calling /api/profile/.
  Future<void> restoreSession() async {
    _begin();
    try {
      await TokenStore.migrateFromSharedPreferencesIfNeeded();
      final refresh = await AuthService.getRefreshToken();
      if (refresh == null) { _done(); return; }
      await AuthService.refreshToken(refresh);
      _user = await AuthService.me();
      _refreshToken = refresh;
      _done();
    } catch (_) {
      // refresh expired / revoked — stay logged out
      await AuthService.clearTokens();
      _done();
    }
  }

  // ── logout ────────────────────────────────────────────────────────────────
  Future<void> logout() async {
    if (_refreshToken != null) {
      await AuthService.logout(_refreshToken!);
    } else {
      await AuthService.clearTokens();
    }
    _user         = null;
    _refreshToken = null;
    notifyListeners();
  }

  // ── switch mode ───────────────────────────────────────────────────────────
  /// Returns true  → mode switched, update UI.
  /// Returns false → needs activation, caller should navigate to form.
  Future<bool> switchMode() async {
    _begin();
    try {
      _user = await AuthService.switchMode();
      _done();
      return true;
    } on NeedsActivationException {
      _done();
      return false;   // caller navigates to /seller-activation
    } catch (e) {
      _fail(e.toString().replaceFirst('Exception: ', ''));
      return false;
    }
  }

  void clearError() { _error = null; notifyListeners(); }
}
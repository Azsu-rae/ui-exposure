import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds JWT tokens with the right durability for each:
///
///   - **access**  → in-memory only. Never persisted to disk. Re-acquired on
///                   cold start by exchanging the refresh token.
///   - **refresh** → encrypted on-device storage (Keychain on iOS, EncryptedSharedPreferences
///                   on Android). 1-day lifetime per backend; user signs in again after that.
class TokenStore {
  static const _refreshKey = 'refresh_token';
  static const _legacyAccessKey = 'access_token';

  static const _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static String? _access;

  static String? get access => _access;
  static void setAccess(String? value) => _access = value;

  static Future<String?> getRefresh() => _secure.read(key: _refreshKey);

  static Future<void> saveTokens({
    required String access,
    required String refresh,
  }) async {
    _access = access;
    await _secure.write(key: _refreshKey, value: refresh);
  }

  static Future<void> setRefresh(String? value) async {
    if (value == null) {
      await _secure.delete(key: _refreshKey);
    } else {
      await _secure.write(key: _refreshKey, value: value);
    }
  }

  static Future<void> clear() async {
    _access = null;
    await _secure.delete(key: _refreshKey);
  }

  /// One-shot migration: pick up tokens previously persisted in
  /// SharedPreferences and move the refresh half into secure storage.
  /// The legacy access token is discarded — it lives in memory only now.
  static Future<void> migrateFromSharedPreferencesIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final legacyRefresh = prefs.getString(_refreshKey);
    if (legacyRefresh != null && legacyRefresh.isNotEmpty) {
      await _secure.write(key: _refreshKey, value: legacyRefresh);
      await prefs.remove(_refreshKey);
    }
    if (prefs.containsKey(_legacyAccessKey)) {
      await prefs.remove(_legacyAccessKey);
    }
  }
}

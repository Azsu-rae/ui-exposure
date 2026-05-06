import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/user_model.dart';
import 'api_client.dart';
import 'api_config.dart';
import 'token_store.dart';

class AuthService {
  // ── base URL ──────────────────────────────────────────────────────────────
  static String get baseUrl => ApiConfig.userServiceHost;

  // ── token storage ─────────────────────────────────────────────────────────
  // Refresh token → flutter_secure_storage (encrypted, on-device).
  // Access token  → in-memory only. Re-acquired via refresh on cold start.
  static Future<void> _saveTokens(String access, String refresh) =>
      TokenStore.saveTokens(access: access, refresh: refresh);

  static Future<String?> getAccessToken() async => TokenStore.access;

  static Future<String?> getRefreshToken() => TokenStore.getRefresh();

  static Future<void> clearTokens() => TokenStore.clear();

  // ── error helper ──────────────────────────────────────────────────────────
  static String _parseError(Map<String, dynamic> body) {
    if (body.containsKey('detail')) return body['detail'];
    final first = body.values.first;
    if (first is List) return first.first.toString();
    return first.toString();
  }

  // ── register ──────────────────────────────────────────────────────────────
  // Backend expects: username, password, password2, phone, email, role
  static Future<({UserModel user, String access, String refresh})> register({
    required String username,
    required String email,
    required String password,
    String? password2,
    String? phone,
    String  role = 'BUYER',
  }) async {
    final res = await ApiClient.postJson('/api/users/register/', {
      'username':  username,
      'email':     email,
      'password':  password,
      'password2': password2 ?? password,
      'phone':     phone ?? '',
      'role':      role,
    });

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 201) {
      await _saveTokens(
        body['tokens']['access']  as String,
        body['tokens']['refresh'] as String,
      );
      return (
        user:    UserModel.fromJson(body['user']),
        access:  body['tokens']['access']  as String,
        refresh: body['tokens']['refresh'] as String,
      );
    }
    throw Exception(_parseError(body));
  }

  // ── login ─────────────────────────────────────────────────────────────────
  // Backend expects: username, password
  static Future<({UserModel user, String access, String refresh})> login({
    required String username,
    required String password,
  }) async {
    final res = await ApiClient.postJson('/api/users/login/', {
      'username': username,
      'password': password,
    });

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 200) {
      await _saveTokens(
        body['tokens']['access']  as String,
        body['tokens']['refresh'] as String,
      );
      return (
        user:    UserModel.fromJson(body['user']),
        access:  body['tokens']['access']  as String,
        refresh: body['tokens']['refresh'] as String,
      );
    }
    throw Exception(_parseError(body));
  }

  // ── profile (me) ──────────────────────────────────────────────────────────
  static Future<UserModel> me() async {
    final res = await ApiClient.get('/api/profile/');
    if (res.statusCode == 200) {
      return UserModel.fromJson(jsonDecode(res.body));
    }
    throw Exception('Session expired. Please login again.');
  }

  // ── update profile ────────────────────────────────────────────────────────
  static Future<UserModel> updateProfile({
    String? email,
    String? phone,
  }) async {
    final data = <String, dynamic>{};
    if (email != null) data['email'] = email;
    if (phone != null) data['phone'] = phone;

    final res = await ApiClient.putJson('/api/profile/update/', data);
    if (res.statusCode == 200) {
      return UserModel.fromJson(jsonDecode(res.body));
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    throw Exception(_parseError(body));
  }

  // ── update seller profile ─────────────────────────────────────────────────
  static Future<void> updateSellerProfile({
    String? storeName,
    String? chargilyId,
  }) async {
    final data = <String, dynamic>{};
    if (storeName != null)  data['store_name']  = storeName;
    if (chargilyId != null) data['chargily_id'] = chargilyId;

    final res = await ApiClient.putJson('/api/profile/seller/', data);
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      throw Exception(_parseError(body));
    }
  }

  // ── change password ───────────────────────────────────────────────────────
  static Future<void> changePassword({required String oldPassword}) async {
    final res = await ApiClient.postJson(
      '/api/users/change-password/',
      {'old_password': oldPassword},
    );
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      throw Exception(_parseError(body));
    }
  }

  // ── refresh token ─────────────────────────────────────────────────────────
  // Stays on raw http: ApiClient's interceptor calls into this on 401, so it
  // must not loop back through the interceptor.
  static Future<String> refreshToken(String refresh) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/users/refresh/'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'refresh': refresh}),
    );

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final newAccess = body['access'] as String;
      TokenStore.setAccess(newAccess);
      return newAccess;
    }
    throw Exception('Token refresh failed.');
  }

  // ── logout ────────────────────────────────────────────────────────────────
  static Future<void> logout(String refreshToken) async {
    try {
      await ApiClient.postJson(
        '/api/users/logout/',
        {'refresh': refreshToken},
      );
    } catch (_) {
      // even if the request fails, always clear local tokens
    }
    await clearTokens();
  }

  // ── delete account ────────────────────────────────────────────────────────
  static Future<void> deleteAccount() async {
    final res = await ApiClient.delete('/api/profile/delete/');
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw Exception('Failed to delete account.');
    }
    await clearTokens();
  }

  // ── lookup user ───────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>?> lookupUser(String username) async {
    final res = await ApiClient.get(
      '/api/lookup/',
      query: {'username': username},
    );
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    return null;
  }

  // ── switch mode ───────────────────────────────────────────────────────────
  static Future<UserModel> switchMode() async {
    final res = await ApiClient.postRaw('/api/users/switch-mode/');
    final body = jsonDecode(res.body) as Map<String, dynamic>;

    if (res.statusCode == 200) {
      return UserModel.fromJson(body['user']);
    }
    if (res.statusCode == 403) {
      throw NeedsActivationException(
        body['detail'] ?? 'Activate seller first.',
      );
    }
    throw Exception(_parseError(body));
  }
}

// ── custom exception → tells Flutter to navigate to activation form ───────────
class NeedsActivationException implements Exception {
  final String message;
  const NeedsActivationException(this.message);
}

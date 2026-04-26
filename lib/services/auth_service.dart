import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class AuthService {
  // ── platform-aware host ───────────────────────────────────────────────────
  static String get _host {
    if (kIsWeb) return 'http://127.0.0.1:8000';     // Flutter web / Chrome
    return 'http://10.0.2.2:8000';                   // Android emulator
    // Real device → replace with your local IP:
    // return 'http://192.168.1.x:8000';
  }

  // exposed so other files can build URLs without hardcoding
  static String get baseUrl => '$_host/api/users';

  // ── token storage ─────────────────────────────────────────────────────────
  static Future<void> _saveTokens(String access, String refresh) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token',  access);
    await prefs.setString('refresh_token', refresh);
  }

  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  static Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('refresh_token');
  }

  static Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
  }

  // ── headers ───────────────────────────────────────────────────────────────
  static Map<String, String> get _jsonHeaders => {
    'Content-Type': 'application/json',
  };

  static Future<Map<String, String>> get _authHeaders async {
    final token = await getAccessToken();
    return {
      'Content-Type':  'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // ── error helper ──────────────────────────────────────────────────────────
  static String _parseError(Map<String, dynamic> body) {
    if (body.containsKey('detail')) return body['detail'];
    final first = body.values.first;
    if (first is List) return first.first.toString();
    return first.toString();
  }

  // ── register ──────────────────────────────────────────────────────────────
  static Future<({UserModel user, String access, String refresh})> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final bodyStr = jsonEncode({
      'username': username,
      'email':    email,
      'password': password,
    });

    print('── REGISTER DEBUG ───────────────');
    print('URL:  $baseUrl/register/');
    print('BODY: $bodyStr');

    final res = await http.post(
      Uri.parse('$baseUrl/register/'),
      headers: _jsonHeaders,
      body: bodyStr,
    );

    print('STATUS:   ${res.statusCode}');
    print('RESPONSE: ${res.body}');
    print('────────────────────────────────');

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
  static Future<({UserModel user, String access, String refresh})> login({
    required String email,
    required String password,
  }) async {
    final bodyStr = jsonEncode({'email': email, 'password': password});

    print('── LOGIN DEBUG ──────────────────');

    final res = await http.post(
      Uri.parse('$baseUrl/login/'),
      headers: _jsonHeaders,
      body: bodyStr,
    );

    print('STATUS:   ${res.statusCode}');
    print('RESPONSE: ${res.body}');
    print('────────────────────────────────');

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

  // ── me ────────────────────────────────────────────────────────────────────
  static Future<UserModel> me() async {
    final res = await http.get(
      Uri.parse('$baseUrl/me/'),
      headers: await _authHeaders,
    );

    print('── ME DEBUG ─────────────────────');
    print('STATUS:   ${res.statusCode}');
    print('RESPONSE: ${res.body}');
    print('────────────────────────────────');

    if (res.statusCode == 200) {
      return UserModel.fromJson(jsonDecode(res.body));
    }
    throw Exception('Session expired. Please login again.');
  }

  // ── logout ────────────────────────────────────────────────────────────────
  static Future<void> logout(String refreshToken) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/logout/'),
        headers: await _authHeaders,
        body: jsonEncode({'refresh': refreshToken}),
      );
    } catch (_) {
      // even if the request fails, always clear local tokens
    }
    await clearTokens();
  }

  // ── switch mode ───────────────────────────────────────────────────────────
  static Future<UserModel> switchMode() async {
    final res = await http.post(
      Uri.parse('$baseUrl/switch-mode/'),
      headers: await _authHeaders,
    );

    print('── SWITCH MODE DEBUG ────────────');
    print('STATUS:   ${res.statusCode}');
    print('RESPONSE: ${res.body}');
    print('────────────────────────────────');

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
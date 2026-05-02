import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class PaymentService {
  static String get _host {
    if (kIsWeb) return 'http://127.0.0.1:8000';
    return 'http://10.0.2.2:8000';
  }

  static Future<Map<String, String>> get _headers async {
    final token = await AuthService.getAccessToken();
    return {
      'Content-Type':  'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  /// Returns checkout_url for CARD, or null for CASH
  static Future<String?> createPayment({
    required String orderId,
    required double amount,
    required String method, // 'CASH' or 'CARD'
  }) async {
    final response = await http.post(
      Uri.parse('$_host/api/payment/create/'),
      headers: await _headers,
      body: jsonEncode({
        'order_id': orderId,
        'amount':   amount,
        'method':   method.toUpperCase(),
      }),
    );

    print('── PAYMENT CREATE DEBUG ─────────');
    print('STATUS:   ${response.statusCode}');
    print('RESPONSE: ${response.body}');
    print('────────────────────────────────');

    final body = jsonDecode(response.body);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return body['checkout_url']; // null for CASH, URL for CARD
    }
    throw Exception(body['error'] ?? 'Payment failed');
  }
}
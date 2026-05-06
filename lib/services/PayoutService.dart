import 'dart:convert';

import 'api_client.dart';

class PaymentService {
  /// Creates a payment on the payment service.
  /// Returns checkout_url for CARD, or null for CASH.
  // POST /api/payments/create/
  static Future<String?> createPayment({
    required String orderId,
    required int    sellerId,
    required double amount,
    required String method, // 'CASH' or 'CARD'
  }) async {
    final response = await ApiClient.postJson('/api/payments/create/', {
      'order_id':  orderId,
      'seller_id': sellerId,
      'amount':    amount.toString(),
      'method':    method.toUpperCase(),
    });

    final body = jsonDecode(response.body);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return body['checkout_url']; // null for CASH, URL for CARD
    }
    throw Exception(body['error'] ?? body['detail'] ?? 'Payment failed');
  }

  /// List payments visible to the current user.
  // GET /api/payments/
  static Future<List<dynamic>> listPayments() async {
    final response = await ApiClient.get('/api/payments/');
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data is List ? data : (data['results'] ?? []);
    }
    return [];
  }

  /// Get a single payment by ID.
  // GET /api/payments/<id>/
  static Future<Map<String, dynamic>?> getPayment(int paymentId) async {
    final response = await ApiClient.get('/api/payments/$paymentId/');
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  /// Mark cash payment as collected (courier confirms).
  // POST /api/payments/<id>/mark-collected/
  static Future<bool> markCollected(int paymentId) async {
    final response = await ApiClient.postRaw(
      '/api/payments/$paymentId/mark-collected/',
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }
}

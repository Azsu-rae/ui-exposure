import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import '../models/cart_item.dart';

class OrderService {
  static String get _host {
    if (kIsWeb) return 'http://127.0.0.1:8000';
    return 'http://10.0.2.2:8000';
  }

  static Future<Map<String, String>> get _headers async {
    final token = await AuthService.getAccessToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  /// Sends the order details to the backend to create an actual Order and returns checkout_url if CARD
  static Future<Map<String, dynamic>> createOrder({
    required List<CartItem> items,
    required double totalPrice,
    required String shippingAddress,
    required String paymentMethod,
  }) async {
    final itemsJson = items.map((item) {
      int? numericId = int.tryParse(item.product.id);
      if (numericId == null) {
        numericId = int.tryParse(item.product.id.replaceAll(RegExp(r'[^0-9]'), ''));
      }
      return {
        'product_id': numericId ?? 1,
        'quantity': item.quantity,
      };
    }).toList();

    final response = await http.post(
      Uri.parse('$_host/api/orders/create/'),
      headers: await _headers,
      body: jsonEncode({
        'items': itemsJson,
        'shipping_address': shippingAddress,
        'payment_method': paymentMethod.toUpperCase(),
      }),
    );

    print('── ORDER CREATE DEBUG ─────────');
    print('STATUS:   ${response.statusCode}');
    print('RESPONSE: ${response.body}');
    print('────────────────────────────────');

    final body = jsonDecode(response.body);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final orderId = body['order_id'];
      
      // 2. Call Payment Service to register payment & generate real Chargily URL
      final paymentResponse = await http.post(
        Uri.parse('$_host/api/payment/create/'),
        headers: await _headers,
        body: jsonEncode({
          'order_id': orderId,
          'amount': totalPrice,
          'method': paymentMethod.toUpperCase(),
        }),
      );
      
      print('── PAYMENT CREATE DEBUG ─────────');
      print('STATUS:   ${paymentResponse.statusCode}');
      print('RESPONSE: ${paymentResponse.body}');
      print('────────────────────────────────');
      
      final paymentBody = jsonDecode(paymentResponse.body);
      if (paymentResponse.statusCode == 200 || paymentResponse.statusCode == 201) {
        return {
          'order_id': orderId,
          'checkout_url': paymentBody['checkout_url'],
          'status': paymentBody['status'] ?? body['status'] ?? 'Pending',
        };
      } else {
        throw Exception(paymentBody['error'] ?? 'Failed to initialize payment');
      }
    }
    throw Exception(body['error'] ?? body['detail'] ?? 'Failed to place order');
  }

  static Future<List<dynamic>> fetchOrders() async {
    final response = await http.get(
      Uri.parse('$_host/api/orders/'), // Adjust if there is a different get endpoint
      headers: await _headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      throw Exception('Failed to load orders');
    }
  }

  // --- DELIVERY AND PAYMENT POLLING ---

  static Future<Map<String, dynamic>?> fetchDeliveryByOrder(String orderId) async {
    final response = await http.get(
      Uri.parse('$_host/api/delivery/delivery-by-order/$orderId/'),
      headers: await _headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  }

  static Future<Map<String, dynamic>?> fetchPaymentByOrder(String orderId) async {
    final response = await http.get(
      Uri.parse('$_host/api/payment/by-order/$orderId/'),
      headers: await _headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  }

  static Future<bool> confirmDelivery({
    required int paymentId,
    required bool delivered,
    required bool returned,
  }) async {
    final response = await http.post(
      Uri.parse('$_host/api/payment/$paymentId/confirm-delivery/'),
      headers: await _headers,
      body: jsonEncode({
        'delivered': delivered,
        'returned': returned,
      }),
    );

    return response.statusCode == 200 || response.statusCode == 201;
  }

  static Future<bool> startDeliverySimulation(int deliveryId) async {
    final response = await http.post(
      Uri.parse('$_host/api/delivery/deliveries/$deliveryId/start/'),
      headers: await _headers,
      body: jsonEncode({
        'step_min': 3,
        'step_max': 6,
      }),
    );

    return response.statusCode == 200 || response.statusCode == 201;
  }
}

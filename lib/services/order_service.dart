import 'dart:convert';

import 'api_client.dart';
import 'sse_client.dart';
import '../models/cart_item.dart';

class OrderService {
  /// Creates an order and then registers a payment for it.
  /// Returns {order_id, checkout_url, status}.
  // POST /api/orders/    → create order  (store_service)
  // POST /api/payments/create/  → create payment  (payment_service)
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
        'quantity':   item.quantity,
      };
    }).toList();

    final response = await ApiClient.postJson('/api/orders/', {
      'items':            itemsJson,
      'shipping_address': shippingAddress,
      'payment_method':   paymentMethod.toUpperCase(),
    });

    final body = jsonDecode(response.body);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final orderId = body['order_id'] ?? body['id'];

      final paymentResponse = await ApiClient.postJson(
        '/api/payments/create/',
        {
          'order_id':  orderId.toString(),
          'seller_id': body['seller_id'] ?? 1,
          'amount':    totalPrice.toString(),
          'method':    paymentMethod.toUpperCase(),
        },
      );

      final paymentBody = jsonDecode(paymentResponse.body);
      if (paymentResponse.statusCode == 200 || paymentResponse.statusCode == 201) {
        return {
          'order_id':     orderId,
          'checkout_url': paymentBody['checkout_url'],
          'status':       paymentBody['status'] ?? body['status'] ?? 'Pending',
        };
      }
      throw Exception(paymentBody['error'] ?? paymentBody['detail'] ?? 'Failed to initialize payment');
    }
    throw Exception(body['error'] ?? body['detail'] ?? 'Failed to place order');
  }

  // ── list orders ───────────────────────────────────────────────────────────
  // GET /api/orders/
  static Future<List<dynamic>> fetchOrders() async {
    final response = await ApiClient.get('/api/orders/');
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data is List ? data : (data['results'] ?? []);
    }
    throw Exception('Failed to load orders');
  }

  // ── get single order ──────────────────────────────────────────────────────
  // GET /api/orders/<id>/
  static Future<Map<String, dynamic>?> getOrder(String orderId) async {
    final response = await ApiClient.get('/api/orders/$orderId/');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  }

  // ── delivery tracking ─────────────────────────────────────────────────────

  // GET /api/deliveries/   → list, find by order
  //
  // delivery_service projects the Delivery row from an `order.created` event,
  // so the row may not exist for a brief window after POST /api/orders/.
  // [maxRetries]/[retryDelay] let callers tolerate that gap; the tracking
  // screen uses this to show "awaiting dispatch" until the projection lands.
  static Future<Map<String, dynamic>?> fetchDeliveryByOrder(
    String orderId, {
    int maxRetries = 1,
    Duration retryDelay = const Duration(seconds: 2),
  }) async {
    for (var attempt = 0; attempt < maxRetries; attempt++) {
      final response = await ApiClient.get('/api/deliveries/');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> deliveries =
            data is List ? data : (data['results'] ?? []);
        for (final d in deliveries) {
          if (d['order_id']?.toString() == orderId) {
            return d as Map<String, dynamic>;
          }
        }
      }
      if (attempt < maxRetries - 1) {
        await Future.delayed(retryDelay);
      }
    }
    return null;
  }

  // GET /api/deliveries/<id>/stream/   (SSE)
  //
  // Subscribes to live delivery updates. The returned [SseClient] starts
  // immediately; call `.close()` to stop. After two consecutive transport
  // failures, [onFallbackToPolling] fires so the UI can fall back to
  // /api/deliveries/<id>/status/ polling.
  static SseClient streamDelivery({
    required int deliveryId,
    required void Function(Map<String, dynamic> event) onEvent,
    void Function()? onFallbackToPolling,
  }) {
    final client = SseClient(
      path: '/api/deliveries/$deliveryId/stream/',
      onEvent: onEvent,
      onDone: onFallbackToPolling,
    );
    // intentionally not awaited — caller can fire-and-forget
    client.start();
    return client;
  }

  // GET /api/deliveries/<id>/status/
  static Future<Map<String, dynamic>?> fetchDeliveryStatus(int deliveryId) async {
    final response = await ApiClient.get('/api/deliveries/$deliveryId/status/');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  }

  // ── payment lookup ────────────────────────────────────────────────────────

  // GET /api/payments/  → list, filter by order
  static Future<Map<String, dynamic>?> fetchPaymentByOrder(String orderId) async {
    final response = await ApiClient.get('/api/payments/');
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> payments =
          data is List ? data : (data['results'] ?? []);
      for (final p in payments) {
        if (p['order_id']?.toString() == orderId) {
          return p as Map<String, dynamic>;
        }
      }
    }
    return null;
  }

  // GET /api/payments/<id>/
  static Future<Map<String, dynamic>?> getPayment(int paymentId) async {
    final response = await ApiClient.get('/api/payments/$paymentId/');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  }

  // ── mark cash collected (delivery role) ───────────────────────────────────
  // POST /api/payments/<id>/mark-collected/
  static Future<bool> confirmDelivery({
    required int paymentId,
    required bool delivered,
    required bool returned,
  }) async {
    final response = await ApiClient.postRaw(
      '/api/payments/$paymentId/mark-collected/',
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }

  // ── start delivery simulation ─────────────────────────────────────────────
  // POST /api/deliveries/<id>/simulate/start/
  static Future<bool> startDeliverySimulation(int deliveryId) async {
    final response = await ApiClient.postJson(
      '/api/deliveries/$deliveryId/simulate/start/',
      {'step_min': 3, 'step_max': 6},
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }
}

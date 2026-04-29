import 'package:flutter/material.dart';
import '../models/order.dart';
import '../models/cart_item.dart';
import '../services/order_service.dart';

class OrderProvider extends ChangeNotifier {
  List<Order> _orders = [];
  bool _isLoading = false;

  List<Order> get orders => List.unmodifiable(_orders);
  bool get isLoading => _isLoading;

  Order? getOrderById(String id) {
    try {
      return _orders.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> loadOrders() async {
    _isLoading = true;
    notifyListeners();

    try {
      final dataList = await OrderService.fetchOrders();
      _orders = dataList.map((json) {
        // Attempt to parse order from Django
        return Order(
          id: json['order_id']?.toString() ?? 'ORD-${DateTime.now().millisecondsSinceEpoch}',
          items: (json['items'] as List<dynamic>? ?? []).map((ci) => OrderItem(
            productId: ci['product_id']?.toString() ?? ci['product_name'] ?? '0',
            productName: ci['product_name'] ?? 'Unknown',
            imageUrl: 'headphones', // default
            price: double.tryParse(ci['product_price']?.toString() ?? '0') ?? 0.0,
            quantity: ci['quantity'] ?? 1,
          )).toList(),
          totalPrice: double.tryParse(json['total_price']?.toString() ?? '0') ?? 0.0,
          status: _parseStatus(json['delivery_status'] ?? json['status']),
          createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) ?? DateTime.now() : DateTime.now(),
          shippingAddress: json['shipping_address'] ?? '',
          paymentMethod: json['payment_method'] ?? 'Unknown',
        );
      }).toList();
    } catch (e) {
      print('Error fetching orders: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  OrderStatus _parseStatus(String? statusStr) {
    if (statusStr == null) return OrderStatus.placed;
    switch (statusStr.toLowerCase()) {
      case 'in transit':
      case 'shipped':
      case 'confirmed':
        return OrderStatus.shipped;
      case 'delivered': 
        return OrderStatus.delivered;
      default: 
        return OrderStatus.placed;
    }
  }

  Future<String?> placeOrder({
    required List<CartItem> items,
    required double totalPrice,
    required String shippingAddress,
    required String paymentMethod,
  }) async {
    // 1 - Call the backend to create the order
    final response = await OrderService.createOrder(
      items: items,
      totalPrice: totalPrice,
      shippingAddress: shippingAddress,
      paymentMethod: paymentMethod,
    );
    
    // 2 - Reload all orders when success
    await loadOrders();
    
    // 3 - return the checkout flow URL if applicable
    return response['checkout_url'];
  }
}

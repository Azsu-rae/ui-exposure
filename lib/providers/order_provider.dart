import 'package:flutter/material.dart';
import '../models/order.dart';
import '../models/cart_item.dart';
import '../data/mock_data.dart';

class OrderProvider extends ChangeNotifier {
  final List<Order> _orders = List.from(MockData.orders);

  List<Order> get orders => List.unmodifiable(_orders);

  Order? getOrderById(String id) {
    try {
      return _orders.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }

  void placeOrder({
    required List<CartItem> items,
    required double totalPrice,
    required String shippingAddress,
    required String paymentMethod,
  }) {
    final order = Order(
      id: 'ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      items: items
          .map((ci) => OrderItem(
                productId: ci.product.id,
                productName: ci.product.name,
                imageUrl: ci.product.imageUrl,
                price: ci.product.price,
                quantity: ci.quantity,
              ))
          .toList(),
      totalPrice: totalPrice,
      status: OrderStatus.placed,
      createdAt: DateTime.now(),
      shippingAddress: shippingAddress,
      paymentMethod: paymentMethod,
    );
    _orders.insert(0, order);
    notifyListeners();
  }
}

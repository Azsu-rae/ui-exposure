enum OrderStatus { placed, shipped, delivered }

class OrderItem {
  final String productId;
  final String productName;
  final String imageUrl;
  final double price;
  final int quantity;

  const OrderItem({
    required this.productId,
    required this.productName,
    required this.imageUrl,
    required this.price,
    required this.quantity,
  });

  double get total => price * quantity;
}

class Order {
  final String id;
  final List<OrderItem> items;
  final double totalPrice;
  final OrderStatus status;
  final DateTime createdAt;
  final String shippingAddress;
  final String paymentMethod;

  const Order({
    required this.id,
    required this.items,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
    required this.shippingAddress,
    required this.paymentMethod,
  });

  Order copyWith({OrderStatus? status}) {
    return Order(
      id: id,
      items: items,
      totalPrice: totalPrice,
      status: status ?? this.status,
      createdAt: createdAt,
      shippingAddress: shippingAddress,
      paymentMethod: paymentMethod,
    );
  }
}

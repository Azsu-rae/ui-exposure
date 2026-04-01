import 'package:flutter/material.dart';
import '../models/product.dart';
import '../data/mock_data.dart';

class ProductProvider extends ChangeNotifier {
  final List<Product> _products = List.from(MockData.products);
  final Set<String> _likedProductIds = {};

  List<Product> get products => List.unmodifiable(_products);

  List<Product> get approvedProducts =>
      _products.where((p) => !p.isBlocked).toList();

  List<Product> getProductsByStore(String storeId) =>
      _products.where((p) => p.storeId == storeId).toList();

  Product? getProductById(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  bool isLiked(String productId) => _likedProductIds.contains(productId);

  void toggleLike(String productId) {
    if (_likedProductIds.contains(productId)) {
      _likedProductIds.remove(productId);
      final index = _products.indexWhere((p) => p.id == productId);
      if (index >= 0) {
        _products[index] = _products[index].copyWith(
          likes: _products[index].likes - 1,
        );
      }
    } else {
      _likedProductIds.add(productId);
      final index = _products.indexWhere((p) => p.id == productId);
      if (index >= 0) {
        _products[index] = _products[index].copyWith(
          likes: _products[index].likes + 1,
        );
      }
    }
    notifyListeners();
  }

  List<Product> searchProducts(String query) {
    if (query.isEmpty) return approvedProducts;
    final lowerQuery = query.toLowerCase();
    return approvedProducts
        .where((p) =>
            p.name.toLowerCase().contains(lowerQuery) ||
            p.category.toLowerCase().contains(lowerQuery) ||
            p.storeName.toLowerCase().contains(lowerQuery))
        .toList();
  }

  /// Returns true if approved, false if blocked
  Future<bool> addProduct({
    required String name,
    required String description,
    required double price,
    required String storeId,
    required String storeName,
    required String storeAvatarUrl,
  }) async {
    // Simulate AI processing delay
    await Future.delayed(const Duration(seconds: 2));

    // Mock moderation logic
    final lowerName = name.toLowerCase();
    final lowerDesc = description.toLowerCase();
    final isBlocked = lowerName.contains('drug') ||
        lowerName.contains('weapon') ||
        lowerName.contains('illegal') ||
        lowerDesc.contains('drug') ||
        lowerDesc.contains('weapon') ||
        lowerDesc.contains('illegal');

    final newProduct = Product(
      id: 'p_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      description: description,
      price: price,
      imageUrl: 'new_product',
      storeId: storeId,
      storeName: storeName,
      storeAvatarUrl: storeAvatarUrl,
      status: isBlocked ? ProductStatus.blocked : ProductStatus.approved,
      blockReason: isBlocked ? 'AI detected policy violation' : null,
      createdAt: DateTime.now(),
    );

    _products.insert(0, newProduct);
    notifyListeners();
    return !isBlocked;
  }
}

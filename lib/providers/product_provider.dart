import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/product_service.dart';

class ProductProvider extends ChangeNotifier {
  List<Product> _products = [];
  final Set<String> _likedProductIds = {};
  bool _isLoading = false;

  List<Product> get products => List.unmodifiable(_products);
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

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

  Future<void> loadProducts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _products = await ProductService.fetchProducts();
    } catch (e, st) {
      _error = e.toString();
      // Keep this print: we hit it during emulator/web wiring more than once.
      // Look in `flutter run`'s console to see the real cause.
      print('Error fetching products: $e\n$st');
    } finally {
      _isLoading = false;
      notifyListeners();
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
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    final success = await ProductService.addProduct(
      name: name,
      description: description,
      price: price.toString(),
      storeId: storeId,
      imageBytes: imageBytes,
      imageFilename: imageFilename,
    );

    await loadProducts(); // Reload all products from backend
    return success;
  }
}

import 'package:flutter/material.dart';
import '../models/store.dart';
import '../services/store_service.dart';

class StoreProvider extends ChangeNotifier {
  List<Store> _stores = [];
  final Set<String> _followedStoreIds = {};
  bool _isLoading = false;

  List<Store> get stores => List.unmodifiable(_stores);
  bool get isLoading => _isLoading;

  Store? getStoreById(String id) {
    try {
      return _stores.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> loadStores() async {
    _isLoading = true;
    notifyListeners();

    try {
      _stores = await StoreService.fetchStores();
    } catch (e) {
      print('Error fetching stores: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<Store> getStoresByOwner(String ownerId) =>
      _stores.where((s) => s.ownerId == ownerId).toList();

  bool isFollowing(String storeId) =>
      _followedStoreIds.contains(storeId);

  void toggleFollow(String storeId) {
    final index = _stores.indexWhere((s) => s.id == storeId);
    if (index < 0) return;

    if (_followedStoreIds.contains(storeId)) {
      _followedStoreIds.remove(storeId);
      _stores[index] = _stores[index].copyWith(
        followerCount: _stores[index].followerCount - 1,
      );
    } else {
      _followedStoreIds.add(storeId);
      _stores[index] = _stores[index].copyWith(
        followerCount: _stores[index].followerCount + 1,
      );
    }
    notifyListeners();
  }
}

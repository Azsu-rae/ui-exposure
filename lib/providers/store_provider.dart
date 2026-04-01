import 'package:flutter/material.dart';
import '../models/store.dart';
import '../data/mock_data.dart';

class StoreProvider extends ChangeNotifier {
  final List<Store> _stores = List.from(MockData.stores);
  final Set<String> _followedStoreIds = {};

  List<Store> get stores => List.unmodifiable(_stores);

  Store? getStoreById(String id) {
    try {
      return _stores.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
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

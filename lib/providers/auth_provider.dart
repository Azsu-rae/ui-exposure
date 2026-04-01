import 'package:flutter/material.dart';
import '../models/user.dart';
import '../data/mock_data.dart';

class AuthProvider extends ChangeNotifier {
  AppUser? _currentUser;
  bool _isLoggedIn = false;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _isLoggedIn;
  bool get isMerchant => _currentUser?.isMerchant ?? false;

  void login(String email, String password) {
    _currentUser = MockData.currentUser;
    _isLoggedIn = true;
    notifyListeners();
  }

  void register(String name, String email, String password) {
    _currentUser = AppUser(
      id: 'u_new',
      name: name,
      email: email,
      avatarUrl: name.isNotEmpty ? name[0].toUpperCase() : 'U',
      isMerchant: false,
    );
    _isLoggedIn = true;
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    _isLoggedIn = false;
    notifyListeners();
  }

  void toggleMerchant() {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(
        isMerchant: !_currentUser!.isMerchant,
        storeIds: !_currentUser!.isMerchant ? ['s1'] : [],
      );
      notifyListeners();
    }
  }
}

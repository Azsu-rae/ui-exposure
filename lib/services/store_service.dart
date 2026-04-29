import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/store.dart';
import 'auth_service.dart';

class StoreService {
  static String get _host {
    if (kIsWeb) return 'http://127.0.0.1:8000';
    return 'http://10.0.2.2:8000';
  }

  static Future<Map<String, String>> get _headers async {
    final token = await AuthService.getAccessToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<List<Store>> fetchStores() async {
    // Note: Assuming your 'OverviewView' is mapped to `/api/overview/` or similar
    // This parses the nested structure based on OverviewView from Django
    final response = await http.get(
      Uri.parse('$_host/api/overview/'), // Adjust based on urls.py
      headers: await _headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> users = jsonDecode(response.body);
      List<Store> allStores = [];
      
      for (var user in users) {
        final ownerUsername = user['owner'];
        final stores = user['stores'] as List<dynamic>;
        
        for (var json in stores) {
          allStores.add(Store(
            id: json['id']?.toString() ?? 's_${DateTime.now().millisecondsSinceEpoch}',
            name: json['store_name'] ?? 'Unnamed Store',
            description: json['description'] ?? '',
            bannerUrl: 'tech', // Note: missing on backend
            avatarUrl: json['logo'] != null
                ? (json['logo'].toString().startsWith('http')
                    ? json['logo']
                    : '$_host${json['logo']}')
                : 'TZ', // Default missing fields
            rating: double.tryParse(json['rating']?.toString() ?? '5.0') ?? 5.0,
            followerCount: 0,
            ownerId: ownerUsername,
          ));
        }
      }
      return allStores;
    } else {
      throw Exception('Failed to load stores');
    }
  }
}

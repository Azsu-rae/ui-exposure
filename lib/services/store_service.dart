import 'dart:convert';

import '../models/store.dart';
import 'api_client.dart';
import 'api_config.dart';

class StoreService {
  // Base used to absolutise relative image URLs returned by the backend.
  static String get _imageBase => ApiConfig.baseUrl;

  // ── list stores ───────────────────────────────────────────────────────────
  // GET /api/stores/
  static Future<List<Store>> fetchStores() async {
    final response = await ApiClient.get('/api/stores/');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      // DRF ViewSet may return a list or paginated { results: [] }
      final List<dynamic> stores = data is List ? data : (data['results'] ?? []);

      return stores.map((json) => _parseStore(json, fallbackId: null)).toList();
    } else {
      throw Exception('Failed to load stores');
    }
  }

  // ── get single store ──────────────────────────────────────────────────────
  // GET /api/stores/<id>/
  static Future<Store?> getStore(String id) async {
    final response = await ApiClient.get('/api/stores/$id/');
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return _parseStore(json, fallbackId: id);
    }
    return null;
  }

  // ── create store ──────────────────────────────────────────────────────────
  // POST /api/stores/
  // Note: store_service publishes `store.created`, user_service consumes it
  // and promotes the BUYER to SELLER asynchronously. The caller should
  // re-fetch /api/profile/ after this returns before showing merchant UI.
  static Future<Map<String, dynamic>?> createStore({
    required String name,
    required String description,
    String? wilaya,
    String? city,
    String? ccp,
  }) async {
    final response = await ApiClient.postJson('/api/stores/', {
      'name':        name,
      'description': description,
      'wilaya':      wilaya ?? '',
      'city':        city ?? '',
      'ccp':         ccp ?? '',
    });

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  // ── update store ──────────────────────────────────────────────────────────
  // PATCH /api/stores/<id>/
  static Future<bool> updateStore(String id, Map<String, dynamic> fields) async {
    final response = await ApiClient.patchJson('/api/stores/$id/', fields);
    return response.statusCode == 200;
  }

  // ── delete store ──────────────────────────────────────────────────────────
  // DELETE /api/stores/<id>/
  static Future<bool> deleteStore(String id) async {
    final response = await ApiClient.delete('/api/stores/$id/');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  // ── fetch store page (social service) ─────────────────────────────────────
  // GET /api/pages/<storeId>/  →  store info + aggregate rating + posts
  static Future<Map<String, dynamic>?> fetchPageDetail(String storeId) async {
    final response = await ApiClient.get('/api/pages/$storeId/');
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  // ── list products for a store (store service) ─────────────────────────────
  // GET /api/products/?store_id=<id>
  static Future<List<dynamic>> fetchStoreProducts(String storeId) async {
    final response = await ApiClient.get(
      '/api/products/',
      query: {'store_id': storeId},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data is List ? data : (data['results'] ?? []);
    }
    return [];
  }

  // ── helpers ───────────────────────────────────────────────────────────────
  static Store _parseStore(Map<String, dynamic> json, {String? fallbackId}) {
    final logo = json['logo'];
    final avatar = logo == null
        ? 'TZ'
        : (logo.toString().startsWith('http')
            ? logo.toString()
            : '$_imageBase$logo');
    return Store(
      id: json['id']?.toString() ??
          fallbackId ??
          's_${DateTime.now().millisecondsSinceEpoch}',
      name: json['name'] ?? json['store_name'] ?? 'Unnamed Store',
      description: json['description'] ?? '',
      bannerUrl: 'tech',
      avatarUrl: avatar,
      rating: double.tryParse(json['rating']?.toString() ?? '5.0') ?? 5.0,
      followerCount: json['follower_count'] ?? 0,
      ownerId: json['seller_id']?.toString() ??
          json['owner']?.toString() ??
          '',
    );
  }
}

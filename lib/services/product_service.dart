import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/product.dart';
import 'auth_service.dart';

class ProductService {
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

  static Future<List<Product>> fetchProducts() async {
    final response = await http.get(
      Uri.parse('$_host/api/social/feed/'),
      headers: await _headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> body = jsonDecode(response.body);
      return body.map((json) {
        final productJson = json['product'] ?? {};
        final storeJson = json['page'] ?? {};
        
        final productIdStr = productJson['id'] != null 
            ? productJson['id'].toString() 
            : 'mock_id_${DateTime.now().millisecondsSinceEpoch}';

        return Product(
          id: productIdStr,
          postId: json['id']?.toString(), // the Social Post ID
          name: json['title'] ?? productJson['name'] ?? 'Unnamed Product',
          description: json['description'] ?? productJson['description'] ?? 'No description available',
          price: double.tryParse(productJson['price']?.toString() ?? '0') ?? 0.0,
          imageUrl: productJson['image'] != null
              ? (productJson['image'].toString().startsWith('http')
                  ? productJson['image']
                  : '$_host${productJson['image']}')
              : 'headphones',
          storeId: storeJson['id'] != null ? storeJson['id'].toString() : '1',
          storeName: storeJson['name'] ?? storeJson['store_name'] ?? 'Unknown Store',
          storeAvatarUrl: storeJson['logo'] != null
              ? (storeJson['logo'].toString().startsWith('http')
                  ? storeJson['logo']
                  : '$_host${storeJson['logo']}')
              : 'TZ',
          status: (productJson['is_blocked'] == true) ? ProductStatus.blocked : ProductStatus.approved,
          category: productJson['category'] ?? 'General',
          likes: json['likes'] ?? 0,
          commentCount: json['commentCount'] ?? 0,
          createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) ?? DateTime.now() : DateTime.now(),
        );
      }).toList();
    } else {
      throw Exception('Failed to load products');
    }
  }

  static Future<bool> addProduct({
    required String name,
    required String description,
    required String price,
    required String storeId,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    final token = await AuthService.getAccessToken();
    final request = http.MultipartRequest('POST', Uri.parse('$_host/api/products/'));
    
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    
    request.fields['name'] = name;
    request.fields['description'] = description;
    request.fields['price'] = price;
    request.fields['store'] = storeId;
    
    if (imageBytes != null && imageFilename != null) {
      request.files.add(http.MultipartFile.fromBytes('image', imageBytes, filename: imageFilename));
    }
    
    final response = await request.send();
    if (response.statusCode == 200 || response.statusCode == 201) {
      final resBody = await response.stream.bytesToString();
      final data = jsonDecode(resBody);
      return data['is_blocked'] == false;
    }
    return false;
  }

  // --- SOCIAL SERVICE: REVIEWS ---

  static Future<List<dynamic>> fetchReviews(String postId) async {
    final response = await http.get(
      Uri.parse('$_host/api/social/post/$postId/reviews/'),
      headers: await _headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return [];
  }

  static Future<bool> addReview(String postId, int stars, String comment) async {
    final payload = jsonEncode({
      'post_id': postId,
      'stars': stars,
      'comment': comment,
    });
    final response = await http.post(
      Uri.parse('$_host/api/social/add-review/'),
      headers: await _headers,
      body: payload,
    );

    return response.statusCode == 200 || response.statusCode == 201;
  }
}

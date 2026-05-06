import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/product.dart';
import 'api_client.dart';
import 'api_config.dart';

class ProductService {
  // Used to absolutise relative image URLs the backend returns.
  static String get _imageBase => ApiConfig.baseUrl;

  // ── fetch feed (social service) ───────────────────────────────────────────
  // GET /api/posts/?offset=0&limit=50
  static Future<List<Product>> fetchProducts({int offset = 0, int limit = 50}) async {
    final response = await ApiClient.get(
      '/api/posts/',
      query: {'offset': offset, 'limit': limit},
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to load products (${response.statusCode}): ${response.body}');
    }
    return _parsePosts(response.body);
  }

  // ── search posts (social service) ─────────────────────────────────────────
  // GET /api/search/?q=query
  static Future<List<Product>> searchProducts(String query, {String? category}) async {
    final params = <String, dynamic>{'q': query};
    if (category != null && category.isNotEmpty) params['category'] = category;

    final response = await ApiClient.get('/api/search/', query: params);
    if (response.statusCode == 200) {
      return _parsePosts(response.body);
    }
    return [];
  }

  // social_service may return either a flat array or a DRF-paginated envelope
  // ({count, next, previous, results}); accept both.
  static List<Product> _parsePosts(String body) {
    final decoded = jsonDecode(body);
    final List<dynamic> items = decoded is List
        ? decoded
        : (decoded is Map<String, dynamic> ? (decoded['results'] ?? const []) as List<dynamic> : const []);
    return items
        .map((json) => _parseProduct(json as Map<String, dynamic>))
        .toList();
  }

  // ── fetch post detail (social service) ────────────────────────────────────
  // GET /api/posts/<postId>/
  static Future<Map<String, dynamic>?> fetchPostDetail(String postId) async {
    final response = await ApiClient.get('/api/posts/$postId/');
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  // ── add product (store service) ───────────────────────────────────────────
  // POST /api/products/
  static Future<bool> addProduct({
    required String name,
    required String description,
    required String price,
    required String storeId,
    int stock = 50,
    String category = 'General',
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    if (imageBytes != null && imageFilename != null) {
      final response = await ApiClient.sendMultipart(
        '/api/products/',
        (uri) {
          final r = http.MultipartRequest('POST', uri)
            ..fields['name']        = name
            ..fields['description'] = description
            ..fields['price']       = price
            ..fields['store_id']    = storeId
            ..fields['stock']       = stock.toString()
            ..fields['category']    = category
            ..files.add(http.MultipartFile.fromBytes(
              'image',
              imageBytes,
              filename: imageFilename,
            ));
          return r;
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = await response.stream.bytesToString();
        final data = jsonDecode(body);
        return data['is_blocked'] == false;
      }
      return false;
    }

    final response = await ApiClient.postJson('/api/products/', {
      'store_id':    int.tryParse(storeId) ?? storeId,
      'name':        name,
      'description': description,
      'price':       price,
      'stock':       stock,
      'category':    category,
    });
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      return data['is_blocked'] == false;
    }
    return false;
  }

  // ── create post (social service) ──────────────────────────────────────────
  // POST /api/posts/create/
  // Multipart when an image is attached (required if you want the post to
  // appear publicly — image-less posts are auto-approved synchronously, but
  // image posts go through moderation_service via RabbitMQ and the
  // returned `moderation_status` will be PENDING for a few seconds).
  static Future<Map<String, dynamic>?> createPost({
    required int productId,
    required String title,
    required String description,
    String category = 'General',
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    if (imageBytes != null && imageFilename != null) {
      final response = await ApiClient.sendMultipart(
        '/api/posts/create/',
        (uri) {
          final r = http.MultipartRequest('POST', uri)
            ..fields['product_id']  = productId.toString()
            ..fields['title']       = title
            ..fields['description'] = description
            ..fields['category']    = category
            ..files.add(http.MultipartFile.fromBytes(
              'image',
              imageBytes,
              filename: imageFilename,
            ));
          return r;
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = await response.stream.bytesToString();
        return jsonDecode(body) as Map<String, dynamic>;
      }
      return null;
    }

    final response = await ApiClient.postJson('/api/posts/create/', {
      'product_id':  productId,
      'title':       title,
      'description': description,
      'category':    category,
    });
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  // ── delete post (social service) ──────────────────────────────────────────
  // DELETE /api/posts/<postId>/delete/
  static Future<bool> deletePost(String postId) async {
    final response = await ApiClient.delete('/api/posts/$postId/delete/');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  // ── fetch reviews (from post detail, social service) ──────────────────────
  static Future<List<dynamic>> fetchReviews(String postId) async {
    final detail = await fetchPostDetail(postId);
    if (detail != null && detail['reviews'] != null) {
      return detail['reviews'] as List<dynamic>;
    }
    return [];
  }

  // ── add review (social service) ───────────────────────────────────────────
  // POST /api/reviews/create/
  static Future<bool> addReview(String postId, int stars, String comment) async {
    final response = await ApiClient.postJson('/api/reviews/create/', {
      'post_id': int.tryParse(postId) ?? postId,
      'stars':   stars,
      'comment': comment,
    });
    return response.statusCode == 200 || response.statusCode == 201;
  }

  // ── delete review (social service) ────────────────────────────────────────
  // DELETE /api/reviews/<reviewId>/delete/
  static Future<bool> deleteReview(String reviewId) async {
    final response = await ApiClient.delete('/api/reviews/$reviewId/delete/');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  // ── fetch page detail (social service, store page) ────────────────────────
  // GET /api/pages/<storeId>/
  static Future<Map<String, dynamic>?> fetchPageDetail(String storeId) async {
    final response = await ApiClient.get('/api/pages/$storeId/');
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  // ── moderation pre-flight (moderation_service) ────────────────────────────
  // POST /api/moderation/moderate/
  // Optional UX shortcut: lets the seller find out an image will be rejected
  // before they bother uploading it. The async pipeline is still the
  // authority — even an "approved" preflight result can flip to REJECTED.
  // Returns: {approved, reason, detections, model}.
  static Future<Map<String, dynamic>?> moderateImage({
    required List<int> imageBytes,
    required String filename,
  }) async {
    final response = await ApiClient.sendMultipart(
      '/api/moderation/moderate/',
      (uri) => http.MultipartRequest('POST', uri)
        ..files.add(http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: filename,
        )),
    );
    if (response.statusCode == 200 || response.statusCode == 400) {
      final body = await response.stream.bytesToString();
      return jsonDecode(body) as Map<String, dynamic>;
    }
    return null;
  }

  // ── helpers ───────────────────────────────────────────────────────────────
  static Product _parseProduct(Map<String, dynamic> json) {
    final productJson = (json['product'] ?? const {}) as Map<String, dynamic>;
    final storeJson = (json['page'] ?? json['store'] ?? const {}) as Map<String, dynamic>;

    final productIdStr = productJson['id'] != null
        ? productJson['id'].toString()
        : 'mock_id_${DateTime.now().millisecondsSinceEpoch}';

    final productImage = productJson['image'];
    final imageUrl = productImage == null
        ? 'headphones'
        : (productImage.toString().startsWith('http')
            ? productImage.toString()
            : '$_imageBase$productImage');

    final storeLogo = storeJson['logo'];
    final storeAvatar = storeLogo == null
        ? 'TZ'
        : (storeLogo.toString().startsWith('http')
            ? storeLogo.toString()
            : '$_imageBase$storeLogo');

    return Product(
      id: productIdStr,
      postId: json['id']?.toString(),
      name: json['title'] ?? productJson['name'] ?? 'Unnamed Product',
      description: json['description'] ?? productJson['description'] ?? 'No description available',
      price: double.tryParse(productJson['price']?.toString() ?? '0') ?? 0.0,
      imageUrl: imageUrl,
      storeId: storeJson['id']?.toString() ?? '1',
      storeName: storeJson['name'] ?? storeJson['store_name'] ?? 'Unknown Store',
      storeAvatarUrl: storeAvatar,
      status: (productJson['is_blocked'] == true)
          ? ProductStatus.blocked
          : ProductStatus.approved,
      category: json['category'] ?? productJson['category'] ?? 'General',
      likes: json['likes'] ?? 0,
      commentCount: json['commentCount'] ?? json['review_count'] ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at']) ?? DateTime.now()
          : DateTime.now(),
      moderationStatus: parseModerationStatus(json['moderation_status']),
      moderationReason: json['moderation_reason']?.toString(),
    );
  }
}

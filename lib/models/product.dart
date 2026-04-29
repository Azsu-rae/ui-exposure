enum ProductStatus { approved, blocked }

class Product {
  final String id;
  final String? postId;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String storeId;
  final String storeName;
  final String storeAvatarUrl;
  final ProductStatus status;
  final String? blockReason;
  final String category;
  final int likes;
  final int commentCount;
  final DateTime createdAt;

  const Product({
    required this.id,
    this.postId,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.storeId,
    required this.storeName,
    required this.storeAvatarUrl,
    this.status = ProductStatus.approved,
    this.blockReason,
    this.category = 'General',
    this.likes = 0,
    this.commentCount = 0,
    required this.createdAt,
  });

  bool get isBlocked => status == ProductStatus.blocked;

  Product copyWith({
    String? postId,
    String? name,
    String? description,
    double? price,
    String? imageUrl,
    ProductStatus? status,
    String? blockReason,
    int? likes,
    int? commentCount,
  }) {
    return Product(
      id: id,
      postId: postId ?? this.postId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      storeId: storeId,
      storeName: storeName,
      storeAvatarUrl: storeAvatarUrl,
      status: status ?? this.status,
      blockReason: blockReason ?? this.blockReason,
      category: category,
      likes: likes ?? this.likes,
      commentCount: commentCount ?? this.commentCount,
      createdAt: createdAt,
    );
  }
}

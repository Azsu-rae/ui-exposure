enum ProductStatus { approved, blocked }

/// Moderation verdict on the *post image* (not the product). The image is
/// routed through moderation_service via RabbitMQ after a post is created;
/// the verdict updates this field a few seconds later.
enum PostModerationStatus { pending, approved, rejected }

PostModerationStatus parseModerationStatus(dynamic raw) {
  switch (raw?.toString().toUpperCase()) {
    case 'PENDING':
      return PostModerationStatus.pending;
    case 'REJECTED':
      return PostModerationStatus.rejected;
    case 'APPROVED':
    default:
      return PostModerationStatus.approved;
  }
}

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
  final PostModerationStatus moderationStatus;
  final String? moderationReason;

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
    this.moderationStatus = PostModerationStatus.approved,
    this.moderationReason,
  });

  bool get isBlocked => status == ProductStatus.blocked;
  bool get isModerationPending =>
      moderationStatus == PostModerationStatus.pending;
  bool get isModerationRejected =>
      moderationStatus == PostModerationStatus.rejected;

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
    PostModerationStatus? moderationStatus,
    String? moderationReason,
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
      moderationStatus: moderationStatus ?? this.moderationStatus,
      moderationReason: moderationReason ?? this.moderationReason,
    );
  }
}

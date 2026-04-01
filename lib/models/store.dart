class Store {
  final String id;
  final String name;
  final String description;
  final String bannerUrl;
  final String avatarUrl;
  final double rating;
  final int followerCount;
  final String ownerId;

  const Store({
    required this.id,
    required this.name,
    required this.description,
    required this.bannerUrl,
    required this.avatarUrl,
    required this.rating,
    this.followerCount = 0,
    required this.ownerId,
  });

  Store copyWith({
    String? name,
    String? description,
    double? rating,
    int? followerCount,
  }) {
    return Store(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      bannerUrl: bannerUrl,
      avatarUrl: avatarUrl,
      rating: rating ?? this.rating,
      followerCount: followerCount ?? this.followerCount,
      ownerId: ownerId,
    );
  }
}

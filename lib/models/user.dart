class AppUser {
  final String id;
  final String name;
  final String email;
  final String avatarUrl;
  final bool isMerchant;
  final List<String> storeIds;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.avatarUrl,
    this.isMerchant = false,
    this.storeIds = const [],
  });

  AppUser copyWith({
    String? name,
    String? email,
    String? avatarUrl,
    bool? isMerchant,
    List<String>? storeIds,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isMerchant: isMerchant ?? this.isMerchant,
      storeIds: storeIds ?? this.storeIds,
    );
  }
}

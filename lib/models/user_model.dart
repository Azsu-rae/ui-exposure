// class AppUser {
//   final String id;
//   final String name;
//   final String email;
//   final String avatarUrl;
//   final bool isMerchant;
//   final List<String> storeIds;
//
//   const AppUser({
//     required this.id,
//     required this.name,
//     required this.email,
//     required this.avatarUrl,
//     this.isMerchant = false,
//     this.storeIds = const [],
//   });
//
//   AppUser copyWith({
//     String? name,
//     String? email,
//     String? avatarUrl,
//     bool? isMerchant,
//     List<String>? storeIds,
//   }) {
//     return AppUser(
//       id: id,
//       name: name ?? this.name,
//       email: email ?? this.email,
//       avatarUrl: avatarUrl ?? this.avatarUrl,
//       isMerchant: isMerchant ?? this.isMerchant,
//       storeIds: storeIds ?? this.storeIds,
//     );
//   }
// }
class UserModel {
  final int    id;
  final String username;
  final String email;
  final String? phone;
  final String? profilePicture;
  final String? wilaya;
  final String? address;
  final bool   isStaff;
  final bool   isActivated;
  final String activeMode;   // "BUYER" or "SELLER"
  final String? storeId;

  const UserModel({
    required this.id,
    required this.username,
    required this.email,
    this.phone,
    this.profilePicture,
    this.wilaya,
    this.address,
    required this.isActivated,
    required this.activeMode,
    required this.isStaff,
    this.storeId,
  });

  bool get isSellerMode => isActivated && activeMode == "SELLER";
  bool get isBuyerMode  => activeMode == "BUYER";

  factory UserModel.fromJson(Map<String, dynamic> json) {
    String? parsedStoreId;
    if (json['seller_profile'] != null && json['seller_profile']['store'] != null) {
      parsedStoreId = json['seller_profile']['store']['id']?.toString();
    }

    return UserModel(
      id:             json['id'],
      username:       json['username'],
      email:          json['email'],
      phone:          json['phone'],
      profilePicture: json['profile_picture'],
      wilaya:         json['wilaya'],
      address:        json['address'],
      isActivated:    json['is_activated'] ?? false,
      isStaff:        json['is_staff'] ?? false,
      activeMode:     json['active_mode']  ?? 'BUYER',
      storeId:        parsedStoreId,
    );
  }
}
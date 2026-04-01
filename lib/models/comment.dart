class Comment {
  final String id;
  final String productId;
  final String userName;
  final String userAvatar;
  final String text;
  final DateTime createdAt;

  const Comment({
    required this.id,
    required this.productId,
    required this.userName,
    required this.userAvatar,
    required this.text,
    required this.createdAt,
  });
}

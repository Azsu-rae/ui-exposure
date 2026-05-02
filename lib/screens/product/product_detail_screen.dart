import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/comment.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../theme/ui_helpers.dart';
import '../../theme/app_theme.dart';

import '../../services/product_service.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  List<dynamic> comments = [];
  bool isLoadingReviews = true;
  int _selectedStars = 5;
  final TextEditingController _reviewController = TextEditingController();

  Future<void> _loadReviews(String? postId) async {
    if (postId == null) {
      setState(() => isLoadingReviews = false);
      return;
    }
    final fetched = await ProductService.fetchReviews(postId);
    setState(() {
      comments = fetched;
      isLoadingReviews = false;
    });
  }

  Future<void> _submitReview(String? postId) async {
    if (postId == null || _reviewController.text.trim().isEmpty) return;
    final success = await ProductService.addReview(
        postId, _selectedStars, _reviewController.text.trim());
    if (success) {
      _reviewController.clear();
      _loadReviews(postId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Review added successfully!')));
      }
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productId = ModalRoute.of(context)!.settings.arguments as String;
    final product = context.watch<ProductProvider>().getProductById(productId);

    if (product == null) {
      return const Scaffold(
        body: Center(child: Text('Product not found')),
      );
    }

    if (isLoadingReviews) {
      _loadReviews(product.postId);
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Product image
          SliverAppBar(
            expandedHeight: 350,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'product_${product.id}',
                child: Container(
                  color: Colors.grey.shade100,
                  child: product.imageUrl.startsWith('http')
                      ? Image.network(
                          product.imageUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: 350,
                        )
                      : Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            size: 100,
                            color: Colors.grey.shade400,
                          ),
                        ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.share_outlined),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Link copied!')),
                  );
                },
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onSelected: (value) {
                  if (value == 'make_post') {
                    Navigator.of(context).pushNamed(
                      '/create-post',
                      arguments: product.id,
                    );
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem<String>(
                    value: 'make_post',
                    child: Row(
                      children: [
                        Icon(Icons.post_add_outlined, size: 20),
                        SizedBox(width: 10),
                        Text('Make a Post'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Store info
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).pushNamed(
                        '/store-profile',
                        arguments: product.storeId,
                      );
                    },
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: AppTheme.primaryColor,
                          backgroundImage: product.storeAvatarUrl.startsWith('http')
                              ? NetworkImage(product.storeAvatarUrl)
                              : null,
                          child: product.storeAvatarUrl.startsWith('http')
                              ? null
                              : Text(
                                  product.storeAvatarUrl.isNotEmpty
                                      ? product.storeAvatarUrl[0].toUpperCase()
                                      : 'S',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          product.storeName,
                          style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          size: 20,
                          color: AppTheme.primaryColor,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Name
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Price
                  Text(
                    '${product.price.toStringAsFixed(0)} DA',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Like/comment row
                  Consumer<ProductProvider>(
                    builder: (context, provider, _) {
                      final isLiked = provider.isLiked(product.id);
                      final p =
                          provider.getProductById(product.id) ?? product;
                      return Row(
                        children: [
                          GestureDetector(
                            onTap: () => provider.toggleLike(product.id),
                            child: Row(
                              children: [
                                Icon(
                                  isLiked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: isLiked
                                      ? AppTheme.secondaryColor
                                      : AppTheme.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${p.likes}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Row(
                            children: [
                              const Icon(
                                Icons.chat_bubble_outline,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${comments.length}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  // Description
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.description,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Category chip
                  Wrap(
                    spacing: 8,
                    children: [
                      Chip(
                        label: Text(product.category),
                        avatar: const Icon(Icons.category, size: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Comments Section Heading
                  Text(
                    'Reviews & Comments (${comments.length})',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // CREATE REVIEW UI
                  if (product.postId != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Write a Review', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Row(
                            children: List.generate(5, (index) {
                              return GestureDetector(
                                onTap: () => setState(() => _selectedStars = index + 1),
                                child: Icon(
                                  index < _selectedStars ? Icons.star : Icons.star_border,
                                  color: Colors.amber,
                                  size: 28,
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _reviewController,
                                  decoration: InputDecoration(
                                    hintText: 'Share your thoughts...',
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.send, color: AppTheme.primaryColor),
                                onPressed: () => _submitReview(product.postId),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),

                  if (comments.isEmpty && !isLoadingReviews)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          'No comments yet',
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      ),
                    )
                  else if (isLoadingReviews)
                    const Center(child: CircularProgressIndicator())
                  else
                    ...comments.map((c) => _CommentTile(commentData: c)),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(20),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    context.read<CartProvider>().addToCart(product);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${product.name} added to cart'),
                        duration: const Duration(seconds: 3),
                        action: SnackBarAction(
                          label: 'VIEW CART',
                          onPressed: () {
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            Navigator.of(context).pushNamed('/cart');
                          },
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('Add to Cart'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    context.read<CartProvider>().addToCart(product);
                    Navigator.of(context).pushNamed('/checkout');
                  },
                  icon: const Icon(Icons.flash_on),
                  label: const Text('Buy Now'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final dynamic commentData;

  const _CommentTile({required this.commentData});

  @override
  Widget build(BuildContext context) {
    final userName = commentData['user'] ?? 'Anonymous';
    final userAvatar = userName.isNotEmpty ? userName[0].toUpperCase() : 'U';
    final text = commentData['comment'] ?? '';
    final stars = commentData['stars'] ?? 5;
    final createdAt = commentData['created_at'] != null 
        ? DateTime.tryParse(commentData['created_at']) ?? DateTime.now() 
        : DateTime.now();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppTheme.secondaryColor.withAlpha(51),
            child: Text(
              userAvatar,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTheme.secondaryColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      userName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          i < stars ? Icons.star : Icons.star_border,
                          size: 14,
                          color: Colors.amber,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _timeAgo(createdAt),
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 30) return '${diff.inDays ~/ 30}mo ago';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    return '${diff.inMinutes}m ago';
  }
}
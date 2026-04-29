import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/product.dart';
import '../../../providers/product_provider.dart';
import '../../../theme/ui_helpers.dart';
import '../../../theme/app_theme.dart';

class ProductCard extends StatelessWidget {
  final Product product;

  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).pushNamed(
            '/product-detail',
            arguments: product.id,
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Store header
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).pushNamed(
                        '/store-profile',
                        arguments: product.storeId,
                      );
                    },
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppTheme.primaryColor,
                      child: Text(
                        product.storeAvatarUrl,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.of(context).pushNamed(
                          '/store-profile',
                          arguments: product.storeId,
                        );
                      },
                      child: Text(
                        product.storeName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  Icon(
                    Icons.more_horiz,
                    color: Colors.grey.shade400,
                  ),
                ],
              ),
            ),
            // Product image
            Container(
              height: 280,
              width: double.infinity,
              color: Colors.grey.shade100,
              child: product.imageUrl.startsWith('http')
                  ? Image.network(
                      product.imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 280,
                    )
                  : Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        size: 80,
                        color: Colors.grey.shade400,
                      ),
                    ),
            ),
            // Action buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Consumer<ProductProvider>(
                    builder: (context, provider, _) {
                      final isLiked = provider.isLiked(product.id);
                      return GestureDetector(
                        onTap: () => provider.toggleLike(product.id),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            isLiked
                                ? Icons.favorite
                                : Icons.favorite_border,
                            key: ValueKey(isLiked),
                            color: isLiked
                                ? AppTheme.secondaryColor
                                : AppTheme.textSecondary,
                            size: 26,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 16),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).pushNamed(
                        '/product-detail',
                        arguments: product.id,
                      );
                    },
                    child: const Icon(
                      Icons.chat_bubble_outline,
                      color: AppTheme.textSecondary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  GestureDetector(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Link copied to clipboard!'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                    child: const Icon(
                      Icons.share_outlined,
                      color: AppTheme.textSecondary,
                      size: 24,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${product.price.toStringAsFixed(0)} DA',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Likes count
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Consumer<ProductProvider>(
                builder: (context, provider, _) {
                  final p = provider.getProductById(product.id) ?? product;
                  return Text(
                    '${p.likes} likes',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  );
                },
              ),
            ),
            // Product name and description
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
              child: RichText(
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  style: const TextStyle(color: AppTheme.textPrimary),
                  children: [
                    TextSpan(
                      text: product.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    TextSpan(
                      text: '  ${product.description}',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            // Comments count
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
              child: Text(
                'View all ${product.commentCount} comments',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

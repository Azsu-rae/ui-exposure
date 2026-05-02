import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/product.dart';
import '../../../providers/product_provider.dart';
import '../../../theme/app_theme.dart';

class ProductCard extends StatelessWidget {
  final Product product;

  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE), width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(context).pushNamed(
            '/product-detail',
            arguments: product.id,
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Store header ────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pushNamed(
                      '/store-profile',
                      arguments: product.storeId,
                    ),
                    child: CircleAvatar(
                      radius: 19,
                      backgroundColor: AppTheme.primaryColor,
                      child: Text(
                        product.storeAvatarUrl,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pushNamed(
                        '/store-profile',
                        arguments: product.storeId,
                      ),
                      child: Text(
                        product.storeName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Color(0xFF111111),
                        ),
                      ),
                    ),
                  ),
                  Icon(Icons.more_horiz, color: Colors.grey.shade400),
                ],
              ),
            ),

            // ── Product image ───────────────────────────────────────
            Container(
              height: 280,
              width: double.infinity,
              color: const Color(0xFFF8F8F8),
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
                        size: 72,
                        color: Colors.grey.shade300,
                      ),
                    ),
            ),

            // ── Action row ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Row(
                children: [
                  // Like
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
                                : const Color(0xFF888888),
                            size: 26,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 16),
                  // Comment
                  GestureDetector(
                    onTap: () => Navigator.of(context).pushNamed(
                      '/product-detail',
                      arguments: product.id,
                    ),
                    child: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: Color(0xFF888888),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Share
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
                      color: Color(0xFF888888),
                      size: 24,
                    ),
                  ),
                  const Spacer(),
                  // Price badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Text(
                      '${product.price.toStringAsFixed(0)} DA',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Likes count ─────────────────────────────────────────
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
                      color: Color(0xFF111111),
                    ),
                  );
                },
              ),
            ),

            // ── Name + description ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
              child: RichText(
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  style: const TextStyle(
                      fontSize: 13, color: Color(0xFF111111)),
                  children: [
                    TextSpan(
                      text: product.name,
                      style:
                          const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    TextSpan(
                      text: '  ${product.description}',
                      style:
                          const TextStyle(color: Color(0xFF888888)),
                    ),
                  ],
                ),
              ),
            ),

            // ── Comments link ───────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
              child: Text(
                'View all ${product.commentCount} comments',
                style: const TextStyle(
                  color: Color(0xFFAAAAAA),
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
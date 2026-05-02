import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/product_provider.dart';
import '../../theme/app_theme.dart';
import 'widgets/product_card.dart';
import 'widgets/blocked_product_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      body: Column(
        children: [
          // ── Top bar ───────────────────────────────────────────────
          _TopBar(
            onNotificationTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No new notifications'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
            onMessageTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Messages coming soon!'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),

          // ── Feed ──────────────────────────────────────────────────
          Expanded(
            child: Consumer<ProductProvider>(
              builder: (context, productProvider, _) {
                final products = productProvider.products;

                if (products.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inventory_2_outlined,
                            size: 56, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          'No products yet',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(top: 12, bottom: 32),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    if (product.isBlocked) {
                      return BlockedProductCard(product: product);
                    }
                    return ProductCard(product: product);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top bar (title + notifications + messages) ────────────────────────────────

class _TopBar extends StatelessWidget {
  final VoidCallback onNotificationTap;
  final VoidCallback onMessageTap;

  const _TopBar({
    required this.onNotificationTap,
    required this.onMessageTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFEEEEEE), width: 1),
        ),
      ),
      child: Row(
        children: [
          Text(
            'SocialMart',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
              fontSize: 18,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          Tooltip(
            message: 'Notifications',
            child: GestureDetector(
              onTap: onNotificationTap,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.notifications_outlined,
                  size: 24,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Tooltip(
            message: 'Messages',
            child: GestureDetector(
              onTap: onMessageTap,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.messenger_outline_rounded,
                  size: 24,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
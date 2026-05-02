import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/store_provider.dart';
import '../../providers/product_provider.dart';
import '../../theme/ui_helpers.dart';
import '../../theme/app_theme.dart';

class StoreProfileScreen extends StatelessWidget {
  const StoreProfileScreen({super.key});

  static const _bannerColors = {
    'tech': Color(0xFF6C63FF),
    'fashion': Color(0xFFE76F51),
    'home': Color(0xFF2D6A4F),
    'sport': Color(0xFFE63946),
  };

  @override
  Widget build(BuildContext context) {
    final storeId = ModalRoute.of(context)!.settings.arguments as String;

    return Consumer2<StoreProvider, ProductProvider>(
      builder: (context, storeProvider, productProvider, _) {
        final store = storeProvider.getStoreById(storeId);
        if (store == null) {
          return const Scaffold(
            body: Center(child: Text('Store not found')),
          );
        }

        final products = productProvider.getProductsByStore(storeId);
        final isFollowing = storeProvider.isFollowing(storeId);

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              // Banner
              SliverAppBar(
                expandedHeight: 180,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    color: _bannerColors[store.bannerUrl] ??
                        AppTheme.primaryColor,
                    child: Center(
                      child: Icon(
                        Icons.store,
                        size: 60,
                        color: Colors.white.withAlpha(153),
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundColor: AppTheme.primaryColor,
                            backgroundImage: store.avatarUrl.startsWith('http')
                                ? NetworkImage(store.avatarUrl)
                                : null,
                            child: store.avatarUrl.startsWith('http')
                                ? null
                                : Text(
                                    store.avatarUrl.isNotEmpty ? store.avatarUrl[0].toUpperCase() : 'S',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  store.name,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.star,
                                      size: 18,
                                      color: AppTheme.warningColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      store.rating.toStringAsFixed(1),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Text(
                                      '${store.followerCount} followers',
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        store.description,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: isFollowing
                            ? OutlinedButton(
                                onPressed: () =>
                                    storeProvider.toggleFollow(storeId),
                                child: const Text('Following'),
                              )
                            : ElevatedButton(
                                onPressed: () =>
                                    storeProvider.toggleFollow(storeId),
                                child: const Text('Follow'),
                              ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Products (${products.length})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Products grid
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = products[index];
                      if (product.isBlocked) return const SizedBox.shrink();
                      return GestureDetector(
                        onTap: () {
                          Navigator.of(context).pushNamed(
                            '/product-detail',
                            arguments: product.id,
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(13),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: product.imageUrl.startsWith('http')
                                    ? ClipRRect(
                                        borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(16),
                                        ),
                                        child: Image.network(
                                          product.imageUrl,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    : Container(
                                        decoration: BoxDecoration(
                                          color: Color(
                                            UIHelpers.getColorForProduct(product.imageUrl),
                                          ),
                                          borderRadius: const BorderRadius.vertical(
                                            top: Radius.circular(16),
                                          ),
                                        ),
                                        child: Center(
                                          child: Icon(
                                            IconData(
                                              UIHelpers.getIconForProduct(product.imageUrl),
                                              fontFamily: 'MaterialIcons',
                                            ),
                                            size: 40,
                                            color: Colors.white.withAlpha(204),
                                          ),
                                        ),
                                      ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${product.price.toStringAsFixed(0)} DA',
                                      style: const TextStyle(
                                        color: AppTheme.primaryColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: products.length,
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 32),
              ),
            ],
          ),
        );
      },
    );
  }
}

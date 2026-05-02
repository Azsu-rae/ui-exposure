import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/store_provider.dart';
import '../../providers/product_provider.dart';
import '../../theme/app_theme.dart';
import '../../theme/ui_helpers.dart';

class StoreProfileScreen extends StatefulWidget {
  const StoreProfileScreen({super.key});

  @override
  State<StoreProfileScreen> createState() => _StoreProfileScreenState();
}

class _StoreProfileScreenState extends State<StoreProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _displayedProductCount = 8;

  static const _tabs = ['Products', 'Reviews', 'About', 'Activity'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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

        final allProducts = productProvider.getProductsByStore(storeId);
        final visibleProducts = allProducts
            .where((p) => !p.isBlocked)
            .take(_displayedProductCount)
            .toList();
        final isFollowing = storeProvider.isFollowing(storeId);
        final hasMore = _displayedProductCount < allProducts.where((p) => !p.isBlocked).length;

        return Scaffold(
          backgroundColor: const Color(0xFFF5F6FA),
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              // ── Banner ──────────────────────────────────────────────────
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                backgroundColor: Colors.white,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: _StoreBanner(bannerUrl: store.bannerUrl),
                ),
              ),

              // ── Profile info ─────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Container(
                  color: Colors.white,
                  child: Column(
                    children: [
                      _StoreProfileHeader(
                        store: store,
                        isFollowing: isFollowing,
                        onToggleFollow: () => storeProvider.toggleFollow(storeId),
                        onMessage: () {/* open chat */},
                      ),
                      _StoreStats(store: store),
                      const SizedBox(height: 16),
                      // Tab bar
                      TabBar(
                        controller: _tabController,
                        labelColor: AppTheme.primaryColor,
                        unselectedLabelColor: const Color(0xFF9E9E9E),
                        indicatorColor: AppTheme.primaryColor,
                        indicatorWeight: 2.5,
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        unselectedLabelStyle: const TextStyle(
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                        ),
                        tabs: _tabs
                            .map((t) => Tab(
                                  text: t == 'Products'
                                      ? 'Products (${allProducts.where((p) => !p.isBlocked).length})'
                                      : t,
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // ── Tab content ─────────────────────────────────────────────
            body: TabBarView(
              controller: _tabController,
              children: [
                // Products tab
                _ProductsTab(
                  visibleProducts: visibleProducts,
                  hasMore: hasMore,
                  onLoadMore: () {
                    setState(() => _displayedProductCount += 8);
                  },
                ),

                // Reviews (placeholder)
                const Center(
                  child: Text('Reviews coming soon', style: TextStyle(color: Color(0xFF9E9E9E))),
                ),

                // About (placeholder)
                const Center(
                  child: Text('About coming soon', style: TextStyle(color: Color(0xFF9E9E9E))),
                ),

                // Activity (placeholder)
                const Center(
                  child: Text('Activity coming soon', style: TextStyle(color: Color(0xFF9E9E9E))),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Banner
// ─────────────────────────────────────────────────────────────────────────────

class _StoreBanner extends StatelessWidget {
  final String bannerUrl;

  static const _fallbackColors = {
    'tech': Color(0xFF6C63FF),
    'fashion': Color(0xFFE76F51),
    'home': Color(0xFF2D6A4F),
    'sport': Color(0xFFE63946),
  };

  const _StoreBanner({required this.bannerUrl});

  @override
  Widget build(BuildContext context) {
    if (bannerUrl.startsWith('http')) {
      return Image.network(
        bannerUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    final color = _fallbackColors[bannerUrl] ?? AppTheme.primaryColor;
    return Container(
      color: color,
      child: Center(
        child: Icon(Icons.store, size: 60, color: Colors.white.withAlpha(153)),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Profile header (avatar + name + description + buttons)
// ─────────────────────────────────────────────────────────────────────────────

class _StoreProfileHeader extends StatelessWidget {
  final dynamic store;
  final bool isFollowing;
  final VoidCallback onToggleFollow;
  final VoidCallback onMessage;

  const _StoreProfileHeader({
    required this.store,
    required this.isFollowing,
    required this.onToggleFollow,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Avatar
              CircleAvatar(
                radius: 36,
                backgroundColor: AppTheme.primaryColor,
                backgroundImage: store.avatarUrl.startsWith('http')
                    ? NetworkImage(store.avatarUrl)
                    : null,
                child: store.avatarUrl.startsWith('http')
                    ? null
                    : Text(
                        store.avatarUrl.isNotEmpty
                            ? store.avatarUrl[0].toUpperCase()
                            : 'S',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              // Name + description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      store.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF9E9E9E),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Follow + Message buttons
              Column(
                children: [
                  _ActionButton(
                    label: isFollowing ? 'Following' : 'Follow',
                    isPrimary: !isFollowing,
                    onTap: onToggleFollow,
                  ),
                  const SizedBox(height: 6),
                  _ActionButton(
                    label: 'Message',
                    isPrimary: false,
                    onTap: onMessage,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 86,
        height: 32,
        decoration: BoxDecoration(
          color: isPrimary ? AppTheme.primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isPrimary ? AppTheme.primaryColor : const Color(0xFFE0E0E0),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isPrimary ? Colors.white : const Color(0xFF1A1A2E),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stats row: rating · followers · following
// ─────────────────────────────────────────────────────────────────────────────

class _StoreStats extends StatelessWidget {
  final dynamic store;

  const _StoreStats({required this.store});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _StatItem(
            value: store.rating.toStringAsFixed(1),
            label: 'Reviews',
            icon: Icons.star_rounded,
            iconColor: AppTheme.warningColor,
          ),
          const SizedBox(width: 24),
          _StatItem(
            value: _formatCount(store.followerCount),
            label: 'Followers',
          ),
        ],
      ),
    );
  }

  String _formatCount(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return '$n';
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  final IconData? icon;
  final Color? iconColor;

  const _StatItem({
    required this.value,
    required this.label,
    this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 2),
        ],
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A2E),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF9E9E9E),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Products tab
// ─────────────────────────────────────────────────────────────────────────────

class _ProductsTab extends StatefulWidget {
  final List<dynamic> visibleProducts;
  final bool hasMore;
  final VoidCallback onLoadMore;

  const _ProductsTab({
    required this.visibleProducts,
    required this.hasMore,
    required this.onLoadMore,
  });

  @override
  State<_ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<_ProductsTab> {
  String _sortLabel = 'Newest';

  static const _sortOptions = ['Newest', 'Price: Low–High', 'Price: High–Low', 'Rating'];

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // Header row
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Featured Products',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                GestureDetector(
                  onTap: () => _showSortSheet(context),
                  child: Row(
                    children: [
                      const Icon(Icons.sort_rounded, size: 18, color: Color(0xFF9E9E9E)),
                      const SizedBox(width: 4),
                      Text(
                        'Sort by: $_sortLabel',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9E9E9E),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Grid
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.72,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final product = widget.visibleProducts[index];
                return _ProductCard(product: product);
              },
              childCount: widget.visibleProducts.length,
            ),
          ),
        ),

        // Load More button
        if (widget.hasMore)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 48),
              child: OutlinedButton(
                onPressed: widget.onLoadMore,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE0E0E0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  foregroundColor: const Color(0xFF1A1A2E),
                ),
                child: const Text(
                  'Load More Products',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
            ),
          ),

        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }

  void _showSortSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _sortOptions
              .map(
                (opt) => ListTile(
                  title: Text(opt),
                  trailing: opt == _sortLabel
                      ? const Icon(Icons.check, color: AppTheme.primaryColor)
                      : null,
                  onTap: () {
                    setState(() => _sortLabel = opt);
                    Navigator.pop(context);
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Product card
// ─────────────────────────────────────────────────────────────────────────────

class _ProductCard extends StatefulWidget {
  final dynamic product;

  const _ProductCard({required this.product});

  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> {
  bool _wished = false;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return GestureDetector(
      onTap: () {
        Navigator.of(context).pushNamed('/product-detail', arguments: product.id);
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(10),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image area
            Expanded(
              child: Stack(
                children: [
                  // Product image
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    child: SizedBox.expand(
                      child: product.imageUrl.startsWith('http')
                          ? Image.network(
                              product.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _placeholderImage(product.imageUrl),
                            )
                          : _placeholderImage(product.imageUrl),
                    ),
                  ),

                  // Category badge (top-left)
                  if (product.category != null && (product.category as String).isNotEmpty)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withAlpha(220),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          product.category as String,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                  // Wishlist button (top-right)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                      onTap: () => setState(() => _wished = !_wished),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(20),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Icon(
                          _wished ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          size: 16,
                          color: _wished ? Colors.redAccent : const Color(0xFF9E9E9E),
                        ),
                      ),
                    ),
                  ),

                  // ── 3-dot context menu (bottom-right) ─────────────────
                  Positioned(
                    bottom: 6,
                    right: 6,
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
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
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(120),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.more_vert,
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Info area
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${product.price.toStringAsFixed(0)} DA',
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      if (product.category != null && (product.category as String).isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0EFFF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            product.category as String,
                            style: const TextStyle(
                              fontSize: 9,
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholderImage(String imageUrl) {
    return Container(
      color: Color(UIHelpers.getColorForProduct(imageUrl)),
      child: Center(
        child: Icon(
          IconData(
            UIHelpers.getIconForProduct(imageUrl),
            fontFamily: 'MaterialIcons',
          ),
          size: 40,
          color: Colors.white.withAlpha(204),
        ),
      ),
    );
  }
}
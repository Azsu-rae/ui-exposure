import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/store_provider.dart';
import '../../providers/order_provider.dart';
import '../../theme/app_theme.dart';
import '../home/home_screen.dart';
import '../search/search_screen.dart';
import '../cart/cart_screen.dart';
import '../profile/profile_screen.dart';
import '../admin/payouts_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().loadProducts();
      context.read<StoreProvider>().loadStores();
      context.read<OrderProvider>().loadOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final bool isStaff = user?.isStaff ?? false;

    final screens = [
      const HomeScreen(),
      const SearchScreen(),
      const CartScreen(),
      const ProfileScreen(),
      if (isStaff) const PayoutsScreen(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      // No bottomNavigationBar — navigation lives entirely in the sidebar
      body: Row(
        children: [
          // ── Sidebar ────────────────────────────────────────────────
          _SideNav(
            currentIndex: _currentIndex,
            isStaff: isStaff,
            onTap: (i) => setState(() => _currentIndex = i),
          ),

          // ── Page area — IndexedStack preserves each screen's state ──
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: screens,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sidebar
// ─────────────────────────────────────────────────────────────────────────────

class _SideNav extends StatelessWidget {
  final int currentIndex;
  final bool isStaff;
  final void Function(int) onTap;

  const _SideNav({
    required this.currentIndex,
    required this.isStaff,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          right: BorderSide(color: Color(0xFFEEEEEE), width: 1),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),

            // ── Logo mark ─────────────────────────────────────────
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),

            const SizedBox(height: 28),

            // ── Nav items ─────────────────────────────────────────
            _NavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              label: 'Home',
              active: currentIndex == 0,
              onTap: () => onTap(0),
            ),
            _NavItem(
              icon: Icons.search_rounded,
              activeIcon: Icons.search_rounded,
              label: 'Search',
              active: currentIndex == 1,
              onTap: () => onTap(1),
            ),

            // Cart with badge
            Consumer<CartProvider>(
              builder: (context, cart, _) => _NavItem(
                icon: Icons.shopping_cart_outlined,
                activeIcon: Icons.shopping_cart_rounded,
                label: 'Cart',
                active: currentIndex == 2,
                badgeCount: cart.itemCount,
                onTap: () => onTap(2),
              ),
            ),

            if (isStaff)
              _NavItem(
                icon: Icons.account_balance_wallet_outlined,
                activeIcon: Icons.account_balance_wallet_rounded,
                label: 'Payouts',
                active: currentIndex == 4,
                onTap: () => onTap(4),
              ),

            const Spacer(),

            Divider(
              indent: 14,
              endIndent: 14,
              color: Colors.grey.shade200,
            ),
            const SizedBox(height: 10),

            // ── Profile avatar at bottom ──────────────────────────
            Tooltip(
              message: 'Profile',
              child: GestureDetector(
                onTap: () => onTap(3),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: currentIndex == 3
                        ? AppTheme.primaryColor.withAlpha(30)
                        : Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person_rounded,
                    color: currentIndex == 3
                        ? AppTheme.primaryColor
                        : Colors.grey.shade400,
                    size: 20,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Single nav item
// ─────────────────────────────────────────────────────────────────────────────

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(
      active ? activeIcon : icon,
      size: 24,
      color: active ? AppTheme.primaryColor : Colors.grey.shade500,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Tooltip(
        message: label,
        preferBelow: false,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: active
                  ? AppTheme.primaryColor.withAlpha(20)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: badgeCount > 0
                  ? Badge(
                      label: Text(
                        '$badgeCount',
                        style: const TextStyle(fontSize: 10),
                      ),
                      backgroundColor: AppTheme.secondaryColor,
                      child: iconWidget,
                    )
                  : iconWidget,
            ),
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final user = auth.user;
          if (user == null) {
            return const Center(child: Text('Not logged in'));
          }

          final isSeller = user.isSellerMode;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // ── Avatar ──────────────────────────────────────────────
                CircleAvatar(
                  radius: 50,
                  backgroundColor: AppTheme.primaryColor,
                  backgroundImage: user.profilePicture != null && user.profilePicture!.startsWith('http')
                      ? NetworkImage(user.profilePicture!)
                      : null,
                  child: user.profilePicture != null && user.profilePicture!.startsWith('http')
                      ? null
                      : Text(
                          user.username.isNotEmpty ? user.username[0].toUpperCase() : 'U',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
                const SizedBox(height: 16),

                Text(
                  user.username,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 16,
                  ),
                ),

                // ── mode badge ───────────────────────────────────────────
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSeller
                        ? AppTheme.successColor.withAlpha(26)
                        : AppTheme.primaryColor.withAlpha(26),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isSeller ? 'Seller Mode' : 'Buyer Mode',
                    style: TextStyle(
                      color: isSeller
                          ? AppTheme.successColor
                          : AppTheme.primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // ── menu items ───────────────────────────────────────────
                _ProfileMenuItem(
                  icon:  Icons.receipt_long_outlined,
                  title: 'My Orders',
                  onTap: () => Navigator.of(context).pushNamed('/orders'),
                ),

                // seller-only items — only visible in seller mode
                if (isSeller) ...[
                  _ProfileMenuItem(
                    icon:  Icons.store_outlined,
                    title: 'My Store',
                    onTap: () {
                      if (user.storeId != null) {
                        Navigator.of(context).pushNamed(
                          '/store-profile',
                          arguments: user.storeId,
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Store ID missing. Please log out and back in.')),
                        );
                      }
                    },
                  ),
                  _ProfileMenuItem(
                    icon:  Icons.add_business_outlined,
                    title: 'Add Product',
                    onTap: () =>
                        Navigator.of(context).pushNamed('/add-product'),
                  ),
                ],

                _ProfileMenuItem(
                  icon:  Icons.document_scanner_outlined,
                  title: 'AI Document Processing',
                  onTap: () =>
                      Navigator.of(context).pushNamed('/document-processing'),
                ),

                // ── switch mode button ────────────────────────────────────
                _SwitchModeButton(auth: auth, isSeller: isSeller),

                _ProfileMenuItem(
                  icon:  Icons.settings_outlined,
                  title: 'Settings',
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Settings coming soon!')),
                  ),
                ),

                const SizedBox(height: 16),

                _ProfileMenuItem(
                  icon:          Icons.logout,
                  title:         'Logout',
                  isDestructive: true,
                  onTap: () async {
                    await auth.logout();
                    if (context.mounted) {
                      Navigator.of(context).pushReplacementNamed('/login');
                    }
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Switch mode button — handles all three states ─────────────────────────────
class _SwitchModeButton extends StatefulWidget {
  final AuthProvider auth;
  final bool isSeller;
  const _SwitchModeButton({required this.auth, required this.isSeller});

  @override
  State<_SwitchModeButton> createState() => _SwitchModeButtonState();
}

class _SwitchModeButtonState extends State<_SwitchModeButton> {
  bool _loading = false;

  Future<void> _onTap() async {
    setState(() => _loading = true);

    final switched = await widget.auth.switchMode();

    if (!mounted) return;
    setState(() => _loading = false);

    if (!switched) {
      // backend returned 403 — user not activated → go to activation form
      Navigator.of(context).pushNamed('/seller-activation');
      return;
    }

    // switched successfully
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.auth.isSellerMode
              ? 'Switched to Seller mode!'
              : 'Switched to Buyer mode',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.isSeller ? 'Switch to Buyer' : 'Become a Seller';
    final icon  = widget.isSeller
        ? Icons.person_outline
        : Icons.store_outlined;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: _loading ? null : _onTap,
        leading: _loading
            ? const SizedBox(
          width:  24,
          height: 24,
          child:  CircularProgressIndicator(strokeWidth: 2),
        )
            : Icon(icon, color: AppTheme.primaryColor),
        title: Text(
          label,
          style: const TextStyle(
            color:      AppTheme.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// ── reusable menu item ────────────────────────────────────────────────────────
class _ProfileMenuItem extends StatelessWidget {
  final IconData     icon;
  final String       title;
  final VoidCallback onTap;
  final bool         isDestructive;

  const _ProfileMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          icon,
          color: isDestructive ? AppTheme.errorColor : AppTheme.textSecondary,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isDestructive ? AppTheme.errorColor : AppTheme.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: isDestructive
              ? AppTheme.errorColor.withAlpha(128)
              : Colors.grey.shade400,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
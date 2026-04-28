import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../services/PayoutService.dart';
import '../../theme/app_theme.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _addressController = TextEditingController();
  final _cityController    = TextEditingController();
  final _phoneController   = TextEditingController();
  String _paymentMethod    = 'cash';
  bool   _loading          = false;

  @override
  void dispose() {
    _addressController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _confirmOrder() async {
    final cart          = context.read<CartProvider>();
    final orderProvider = context.read<OrderProvider>();

    final address = '${_addressController.text.trim()}, ${_cityController.text.trim()}'.trim();

    // 1 — place order locally (keeps your existing mock logic unchanged)
    orderProvider.placeOrder(
      items:           cart.items,
      totalPrice:      cart.totalPrice,
      shippingAddress: address.isEmpty ? '123 Default Street, Algiers' : address,
      paymentMethod:   _paymentMethod == 'cash' ? 'Cash on Delivery' : 'Card',
    );

    // 2 — generate a temp order id for the payment API
    //     (replace with real order ID once you connect OrderProvider to your API)
    final tempOrderId = 'ORD-${DateTime.now().millisecondsSinceEpoch}';

    setState(() => _loading = true);

    try {
      // 3 — call your payment API
      final checkoutUrl = await PaymentService.createPayment(
        orderId: tempOrderId,
        amount:  cart.totalPrice,
        method:  _paymentMethod, // 'cash' or 'card'
      );

      cart.clear();

      if (!mounted) return;
      setState(() => _loading = false);

      // 4 — CARD: open Chargily checkout URL in browser
      if (_paymentMethod == 'card' && checkoutUrl != null) {
        final uri = Uri.parse(checkoutUrl);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open payment page')),
          );
        }
        return;
      }

      // 5 — CASH: show success dialog
      _showSuccessDialog();

    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:         Text('Payment failed: ${e.toString().replaceFirst('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color:  AppTheme.successColor.withAlpha(26),
                shape:  BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                color: AppTheme.successColor,
                size:  60,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Order Confirmed!',
              style: TextStyle(
                fontSize:   22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your order has been placed successfully.\nYou can track it from your profile.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushNamedAndRemoveUntil(
                  '/main',
                      (route) => false,
                );
              },
              child: const Text('Continue Shopping'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Shipping address ──────────────────────────────────────
            const Text(
              'Shipping Address',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText:  'Street Address',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cityController,
              decoration: const InputDecoration(
                labelText:  'City',
                prefixIcon: Icon(Icons.location_city),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller:  _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText:  'Phone Number',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 24),

            // ── Payment method ────────────────────────────────────────
            const Text(
              'Payment Method',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _PaymentOption(
              icon:       Icons.money,
              title:      'Cash on Delivery',
              subtitle:   'Pay when you receive',
              isSelected: _paymentMethod == 'cash',
              onTap:      () => setState(() => _paymentMethod = 'cash'),
            ),
            const SizedBox(height: 8),
            _PaymentOption(
              icon:       Icons.credit_card,
              title:      'Credit / Debit Card',
              subtitle:   'Pay securely online via Chargily',
              isSelected: _paymentMethod == 'card',
              onTap:      () => setState(() => _paymentMethod = 'card'),
            ),
            const SizedBox(height: 24),

            // ── Order summary ─────────────────────────────────────────
            const Text(
              'Order Summary',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color:        Colors.white,
                borderRadius: BorderRadius.circular(16),
                border:       Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  _summaryRow(
                    'Items (${cart.itemCount})',
                    '${cart.totalPrice.toStringAsFixed(0)} DA',
                  ),
                  const SizedBox(height: 8),
                  _summaryRow('Shipping', 'Free'),
                  const Divider(height: 20),
                  _summaryRow(
                    'Total',
                    '${cart.totalPrice.toStringAsFixed(0)} DA',
                    isBold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ── Confirm button ────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (cart.items.isEmpty || _loading) ? null : _confirmOrder,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _loading
                    ? const SizedBox(
                  height: 20,
                  width:  20,
                  child:  CircularProgressIndicator(
                    strokeWidth: 2,
                    color:       Colors.white,
                  ),
                )
                    : Text(
                  _paymentMethod == 'card'
                      ? 'Pay with Card'
                      : 'Confirm Order',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color:      isBold ? AppTheme.textPrimary : AppTheme.textSecondary,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            fontSize:   isBold ? 16 : 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color:      isBold ? AppTheme.primaryColor : AppTheme.textPrimary,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            fontSize:   isBold ? 18 : 14,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// PAYMENT OPTION WIDGET — unchanged
// ─────────────────────────────────────────────

class _PaymentOption extends StatelessWidget {
  final IconData   icon;
  final String     title;
  final String     subtitle;
  final bool       isSelected;
  final VoidCallback onTap;

  const _PaymentOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withAlpha(13)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? AppTheme.primaryColor
                  : AppTheme.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppTheme.primaryColor
                          : AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color:    AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppTheme.primaryColor),
          ],
        ),
      ),
    );
  }
}
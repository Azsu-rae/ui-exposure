import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

// 🔧 adjust this path to where your AuthService lives in your project
import '../../services/auth_service.dart';
// ─────────────────────────────────────────────
// MODEL
// ─────────────────────────────────────────────

class PendingPayout {
  final int id;
  final String orderId;
  final double amount;
  final String method;
  final String status;
  final DateTime? releaseDate;
  final String sellerUsername;
  final String sellerPhone;

  PendingPayout({
    required this.id,
    required this.orderId,
    required this.amount,
    required this.method,
    required this.status,
    this.releaseDate,
    required this.sellerUsername,
    required this.sellerPhone,
  });

  factory PendingPayout.fromJson(Map<String, dynamic> json) {
    return PendingPayout(
      id:             json['id'],
      orderId:        json['order_id'].toString(),
      amount:         double.parse(json['amount'].toString()),
      method:         json['method'] ?? 'CARD',
      status:         json['status'],
      releaseDate:    json['release_date'] != null
          ? DateTime.tryParse(json['release_date'])
          : null,
      sellerUsername: json['seller_username'] ?? 'Unknown',
      sellerPhone:    json['seller_phone'] ?? '',
    );
  }
}

// ─────────────────────────────────────────────
// SERVICE — same pattern as your AuthService
// ─────────────────────────────────────────────

class PayoutService {
  // exact same host logic as AuthService
  static String get _host {
    if (kIsWeb) return 'http://127.0.0.1:8000';
    return 'http://10.0.2.2:8000';
    // real device → 'http://192.168.1.x:8000';
  }

  // uses AuthService.getAccessToken() — same SharedPreferences 'access_token' key
  static Future<Map<String, String>> get _headers async {
    final token = await AuthService.getAccessToken();
    return {
      'Content-Type':  'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // GET /api/payments/pending-payouts/
  static Future<List<PendingPayout>> fetchPendingPayouts() async {
    final url = Uri.parse('$_host/api/payment/pending-payouts/');
    final response = await http.get(url, headers: await _headers);

    print('── PAYOUTS DEBUG ────────────────');
    print('URL:      $url');
    print('STATUS:   ${response.statusCode}');
    print('RESPONSE: ${response.body}');
    print('────────────────────────────────');

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => PendingPayout.fromJson(e)).toList();
    }
    throw Exception('Failed to load payouts (${response.statusCode}): ${response.body}');
  }

  // POST /api/payments/<id>/mark-paid-out/
  static Future<void> markPaidOut(int paymentId, String note) async {
    final url = Uri.parse('$_host/api/payment/$paymentId/mark-paid-out/');
    final response = await http.post(
      url,
      headers: await _headers,
      body: jsonEncode({'note': note}),
    );

    print('── MARK PAID OUT DEBUG ──────────');
    print('URL:      $url');
    print('STATUS:   ${response.statusCode}');
    print('RESPONSE: ${response.body}');
    print('────────────────────────────────');

    if (response.statusCode != 200) {
      throw Exception('Failed to mark paid out (${response.statusCode}): ${response.body}');
    }
  }
}

// ─────────────────────────────────────────────
// SCREEN
// ─────────────────────────────────────────────

class PayoutsScreen extends StatefulWidget {
  const PayoutsScreen({super.key});

  @override
  State<PayoutsScreen> createState() => _PayoutsScreenState();
}

class _PayoutsScreenState extends State<PayoutsScreen>
    with SingleTickerProviderStateMixin {
  late Future<List<PendingPayout>> _future;
  late AnimationController _fadeCtrl;

  static const Color _bg            = Color(0xFFF7F6F3);
  static const Color _surface       = Color(0xFFFFFFFF);
  static const Color _accent        = Color(0xFF1A1A2E);
  static const Color _gold          = Color(0xFFD4A853);
  static const Color _success       = Color(0xFF2D7D46);
  static const Color _danger        = Color(0xFFB33A3A);
  static const Color _textPrimary   = Color(0xFF1A1A2E);
  static const Color _textSecondary = Color(0xFF6B6B80);

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _refresh();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _future = PayoutService.fetchPendingPayouts();
    });
  }

  void _showMarkPaidSheet(BuildContext context, PendingPayout payout) {
    final noteCtrl = TextEditingController();
    bool loading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => AnimatedPadding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom),
          duration: const Duration(milliseconds: 200),
          child: Container(
            decoration: const BoxDecoration(
              color: _surface,
              borderRadius:
              BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDDDE4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // header
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _gold.withAlpha(25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                          Icons.account_balance_wallet_outlined,
                          color: _gold,
                          size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Mark as paid out',
                              style: _ts(17, weight: FontWeight.w600)),
                          Text(payout.sellerUsername,
                              style: _ts(13, color: _textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // amount card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Amount to send',
                              style: _ts(12, color: _textSecondary)),
                          const SizedBox(height: 4),
                          Text(
                            '${payout.amount.toStringAsFixed(0)} DZD',
                            style: _ts(22,
                                weight: FontWeight.w700,
                                color: _textPrimary),
                          ),
                        ],
                      ),
                      _copyButton(payout.amount.toStringAsFixed(0)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // seller phone
                if (payout.sellerPhone.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _bg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Seller phone / CCP',
                                style: _ts(12, color: _textSecondary)),
                            const SizedBox(height: 4),
                            Text(payout.sellerPhone,
                                style:
                                _ts(15, weight: FontWeight.w600)),
                          ],
                        ),
                        _copyButton(payout.sellerPhone),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // CCP ref field
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: 'CCP / BaridiMob reference (optional)',
                    labelStyle: _ts(13, color: _textSecondary),
                    hintText: 'e.g. 0049284746',
                    hintStyle:
                    _ts(13, color: const Color(0xFFBBBBC8)),
                    filled: true,
                    fillColor: _bg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                          color: _accent, width: 1.5),
                    ),
                    prefixIcon: const Icon(
                        Icons.receipt_long_outlined,
                        size: 20),
                  ),
                ),
                const SizedBox(height: 24),

                // confirm button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _success,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    onPressed: loading
                        ? null
                        : () async {
                      setSheet(() => loading = true);
                      try {
                        await PayoutService.markPaidOut(
                            payout.id, noteCtrl.text.trim());
                        if (ctx.mounted) Navigator.pop(ctx);
                        _refresh();
                        if (mounted) {
                          _showSnack(
                              '✓ Marked as paid out', _success);
                        }
                      } catch (e) {
                        setSheet(() => loading = false);
                        if (mounted) {
                          _showSnack('Failed: $e', _danger);
                        }
                      }
                    },
                    child: loading
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white),
                    )
                        : Text('Confirm — sent via CCP',
                        style: _ts(15,
                            weight: FontWeight.w600,
                            color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _copyButton(String value) {
    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: value));
        _showSnack('Copied!', _accent);
      },
      child: Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _accent.withAlpha(12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.copy_rounded, size: 14, color: _accent),
            const SizedBox(width: 4),
            Text('Copy', style: _ts(12, color: _accent)),
          ],
        ),
      ),
    );
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: _ts(13, color: Colors.white)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  static TextStyle _ts(double size,
      {FontWeight weight = FontWeight.w400,
        Color color = _textPrimary}) =>
      TextStyle(fontSize: size, fontWeight: weight, color: color);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Payouts',
                style: _ts(20,
                    weight: FontWeight.w700, color: _textPrimary)),
            Text('Sellers waiting to be paid',
                style: _ts(12, color: _textSecondary)),
          ],
        ),
        actions: [
          IconButton(
            icon:
            const Icon(Icons.refresh_rounded, color: _textPrimary),
            onPressed: _refresh,
            tooltip: 'Refresh',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<List<PendingPayout>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: _accent));
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded,
                        size: 48, color: _textSecondary),
                    const SizedBox(height: 16),
                    Text('Could not load payouts',
                        style: _ts(16, weight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text(snapshot.error.toString(),
                        style: _ts(13, color: _textSecondary),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    TextButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final payouts = snapshot.data ?? [];

          if (payouts.isEmpty) {
            return FadeTransition(
              opacity: _fadeCtrl,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: _success.withAlpha(20),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_rounded,
                          size: 40, color: _success),
                    ),
                    const SizedBox(height: 20),
                    Text('All caught up!',
                        style: _ts(18, weight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text('No pending payouts right now.',
                        style: _ts(14, color: _textSecondary)),
                  ],
                ),
              ),
            );
          }

          return FadeTransition(
            opacity: _fadeCtrl,
            child: Column(
              children: [
                // summary banner
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: _accent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total to pay out',
                              style: _ts(12,
                                  color: Colors.white.withAlpha(160))),
                          const SizedBox(height: 4),
                          Text(
                            '${payouts.fold(0.0, (s, p) => s + p.amount).toStringAsFixed(0)} DZD',
                            style: _ts(22,
                                weight: FontWeight.w700,
                                color: Colors.white),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _gold.withAlpha(40),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${payouts.length} seller${payouts.length > 1 ? 's' : ''}',
                          style: _ts(13,
                              weight: FontWeight.w600, color: _gold),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: ListView.builder(
                    padding:
                    const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: payouts.length,
                    itemBuilder: (context, i) {
                      final p = payouts[i];
                      return _PayoutCard(
                        payout: p,
                        index: i,
                        onPay: () => _showMarkPaidSheet(context, p),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
// PAYOUT CARD
// ─────────────────────────────────────────────

class _PayoutCard extends StatelessWidget {
  final PendingPayout payout;
  final int index;
  final VoidCallback onPay;

  static const Color _bg            = Color(0xFFF7F6F3);
  static const Color _surface       = Color(0xFFFFFFFF);
  static const Color _accent        = Color(0xFF1A1A2E);
  static const Color _textPrimary   = Color(0xFF1A1A2E);
  static const Color _textSecondary = Color(0xFF6B6B80);

  static TextStyle _ts(double size,
      {FontWeight weight = FontWeight.w400,
        Color color = _textPrimary}) =>
      TextStyle(fontSize: size, fontWeight: weight, color: color);

  const _PayoutCard({
    required this.payout,
    required this.index,
    required this.onPay,
  });

  String _timeAgo(DateTime? dt) {
    if (dt == null) return 'Unknown date';
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    return '${diff.inMinutes}m ago';
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + index * 80),
      curve: Curves.easeOut,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)), child: child),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // avatar initial
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _bg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        payout.sellerUsername.isNotEmpty
                            ? payout.sellerUsername[0].toUpperCase()
                            : '?',
                        style: _ts(18, weight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(payout.sellerUsername,
                            style: _ts(15, weight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('Order #${payout.orderId}',
                            style: _ts(12, color: _textSecondary)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                          '${payout.amount.toStringAsFixed(0)} DZD',
                          style: _ts(17, weight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(_timeAgo(payout.releaseDate),
                          style: _ts(11, color: _textSecondary)),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 14),
              const Divider(height: 1, color: Color(0xFFF0EFE9)),
              const SizedBox(height: 14),

              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: payout.method == 'CARD'
                          ? const Color(0xFFE8F0FE)
                          : const Color(0xFFE8F5EC),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          payout.method == 'CARD'
                              ? Icons.credit_card_rounded
                              : Icons.payments_outlined,
                          size: 13,
                          color: payout.method == 'CARD'
                              ? const Color(0xFF1A5FB4)
                              : const Color(0xFF2D7D46),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          payout.method,
                          style: _ts(11,
                              weight: FontWeight.w600,
                              color: payout.method == 'CARD'
                                  ? const Color(0xFF1A5FB4)
                                  : const Color(0xFF2D7D46)),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: onPay,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(
                        color: _accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.send_rounded,
                              size: 15, color: Colors.white),
                          const SizedBox(width: 6),
                          Text('Pay seller',
                              style: _ts(13,
                                  weight: FontWeight.w600,
                                  color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
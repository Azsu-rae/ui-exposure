import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/order.dart';
import '../../providers/order_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/order_service.dart';
import '../../services/sse_client.dart';
import '../../theme/app_theme.dart';

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  Map<String, dynamic>? deliveryData;
  Map<String, dynamic>? paymentData;
  bool isLoading = true;
  bool isConfirming = false;
  bool isSimulating = false;
  Timer? _pollTimer;
  SseClient? _sse;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final orderId = ModalRoute.of(context)!.settings.arguments as String;
      await _fetchTrackingData(orderId);
      _attachLiveUpdates(orderId);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _sse?.close();
    super.dispose();
  }

  void _attachLiveUpdates(String orderId) {
    final deliveryId = int.tryParse(deliveryData?['id']?.toString() ?? '');
    if (deliveryId != null) {
      // SSE keeps us in sync without polling. If transport fails twice in a
      // row, fall back to /status/ polling every 5s as the prompt requires.
      _sse = OrderService.streamDelivery(
        deliveryId: deliveryId,
        onEvent: (event) {
          if (!mounted) return;
          setState(() => deliveryData = {...?deliveryData, ...event});
        },
        onFallbackToPolling: () {
          if (!mounted) return;
          _startPolling(orderId, every: const Duration(seconds: 5));
        },
      );
      return;
    }
    // No delivery row yet — keep polling at the prompt's 1–2s cadence so we
    // pick it up as soon as delivery_service projects it.
    _startPolling(orderId, every: const Duration(seconds: 4));
  }

  void _startPolling(String orderId, {required Duration every}) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(every, (_) {
      if (!mounted) return;
      _fetchTrackingData(orderId, hideLoader: true).then((_) {
        if (_sse == null && deliveryData?['id'] != null) {
          // Delivery row showed up via polling — switch to SSE now.
          _pollTimer?.cancel();
          _attachLiveUpdates(orderId);
        }
      });
    });
  }

  Future<void> _fetchTrackingData(String orderId, {bool hideLoader = false}) async {
    if (!hideLoader) setState(() => isLoading = true);
    try {
      // delivery_service projects the Delivery row from a `order.created`
      // event a moment after POST /api/orders/. The first lookup may miss
      // for ~5–15s, so retry on the initial load before surfacing an error.
      // Subsequent polls don't need to retry — the row already exists.
      final isFirstLoad = deliveryData == null && !hideLoader;
      final delivery = await OrderService.fetchDeliveryByOrder(
        orderId,
        maxRetries: isFirstLoad ? 8 : 1,
        retryDelay: const Duration(seconds: 2),
      );
      final payment = await OrderService.fetchPaymentByOrder(orderId);
      if (mounted) {
        setState(() {
          deliveryData = delivery;
          paymentData = payment;
        });

        final status = deliveryData?['delivery_status'] ?? '';
        if (status == 'Delivered' || status == 'Cancelled') {
          _pollTimer?.cancel();
        }
      }
    } catch (e) {
      print('Tracking error: $e');
    } finally {
      if (mounted && !hideLoader) setState(() => isLoading = false);
    }
  }

  Future<void> _handleStartSimulation() async {
    if (deliveryData == null) return;
    final deliveryIdStr = deliveryData!['id']?.toString() ?? '';
    final deliveryId = int.tryParse(deliveryIdStr);
    if (deliveryId == null) return;

    setState(() => isSimulating = true);
    try {
      final success = await OrderService.startDeliverySimulation(deliveryId);
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Delivery simulation started! (Stages will update randomly)')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Simulation API returned failure.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isSimulating = false);
      }
    }
  }

  Future<void> _handleConfirmDelivery(bool isDelivered) async {
    if (paymentData == null) return;
    final paymentIdStr = paymentData!['id']?.toString() ?? '';
    final paymentId = int.tryParse(paymentIdStr);
    if (paymentId == null) return;

    setState(() => isConfirming = true);
    try {
      final success = await OrderService.confirmDelivery(
        paymentId: paymentId,
        delivered: isDelivered,
        returned: !isDelivered,
      );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(isDelivered
                    ? 'Payment Released to Seller'
                    : 'Refund requested successfully')),
          );
          final orderId = ModalRoute.of(context)!.settings.arguments as String;
          _fetchTrackingData(orderId);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to confirm delivery.')),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() => isConfirming = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderId = ModalRoute.of(context)!.settings.arguments as String;
    final order = context.watch<OrderProvider>().getOrderById(orderId);
    
    if (order == null) {
      return const Scaffold(
        body: Center(child: Text('Order not found')),
      );
    }

    final deliveryStatus = deliveryData?['delivery_status'] ?? 'Pending';
    final deliveryMsg = deliveryData?['message'] ?? 'Waiting for update...';
    
    // Status logic mapping
    final isShipped = deliveryStatus == 'In Transit' || deliveryStatus == 'Delivered';
    final isDelivered = deliveryStatus == 'Delivered';

    // Payment Logic mapping
    final paymentStatus = paymentData?['status'] ?? 'UNKNOWN';
    final canResolve = isDelivered && (paymentStatus == 'HELD' || paymentStatus == 'PENDING');

    // Admin controls mapping - OPEN FOR EVERYONE NOW FOR TESTING
    final canSimulate = (deliveryStatus == 'Pending');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Tracking'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (deliveryData == null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Awaiting delivery dispatch — your order was placed and the courier is being assigned. This usually takes a few seconds.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Status stepper
                  Container(
                    padding: const EdgeInsets.all(20),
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
                      children: [
                        _StatusStep(
                          icon: Icons.receipt_long,
                          title: 'Order Placed',
                          subtitle: _formatDate(order.createdAt),
                          isCompleted: true,
                          isLast: false,
                        ),
                        _StatusStep(
                          icon: Icons.local_shipping,
                          title: 'In Transit',
                          subtitle: isShipped ? deliveryMsg : 'Pending',
                          isCompleted: isShipped,
                          isLast: false,
                        ),
                        _StatusStep(
                          icon: Icons.check_circle,
                          title: 'Delivered',
                          subtitle: isDelivered ? deliveryMsg : 'Pending',
                          isCompleted: isDelivered,
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                  
                  if (canSimulate) ...[
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.speed, color: Colors.blue),
                              const SizedBox(width: 8),
                              const Text(
                                'Simulation Tool (Test Mode)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'You can trigger the backend simulation to fast-forward this order through the routing stages. It will auto-refresh!',
                            style: TextStyle(fontSize: 13, color: Colors.blueGrey),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: isSimulating
                            ? const Center(child: CircularProgressIndicator())
                            : ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                              ),
                              onPressed: _handleStartSimulation,
                              icon: const Icon(Icons.play_arrow, color: Colors.white),
                              label: const Text('Start Fast-Forward Simulation', style: TextStyle(color: Colors.white)),
                            ),
                          )
                        ],
                      ),
                    ),
                  ],

                  if (canResolve) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Action Required',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.redAccent,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Please confirm whether you successfully received this package or returned it to the driver. This safely releases the escrow!',
                            style: TextStyle(height: 1.5),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: isConfirming 
                                ? const Center(child: CircularProgressIndicator())
                                : ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.successColor,
                                  ),
                                  onPressed: () => _handleConfirmDelivery(true),
                                  icon: const Icon(Icons.check, color: Colors.white),
                                  label: const Text('Received It', style: TextStyle(color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: isConfirming 
                                ? const SizedBox.shrink()
                                : OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red,
                                    side: const BorderSide(color: Colors.red),
                                  ),
                                  onPressed: () => _handleConfirmDelivery(false),
                                  icon: const Icon(Icons.close),
                                  label: const Text('Returned It'),
                                ),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),
                  // Order details
                  const Text(
                    'Order Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        ...order.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.productName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        'Qty: ${item.quantity}',
                                        style: const TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${item.total.toStringAsFixed(0)} DA',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              '${order.totalPrice.toStringAsFixed(0)} DA',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Shipping info
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                order.shippingAddress,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.payment,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${order.paymentMethod} (Status: $paymentStatus)',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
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

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _StatusStep extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isCompleted;
  final bool isLast;

  const _StatusStep({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isCompleted,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isCompleted
                    ? AppTheme.successColor
                    : Colors.grey.shade300,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 20,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 40,
                color: isCompleted
                    ? AppTheme.successColor
                    : Colors.grey.shade300,
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color:
                        isCompleted ? AppTheme.textPrimary : Colors.grey.shade400,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: isCompleted
                        ? AppTheme.textSecondary
                        : Colors.grey.shade400,
                  ),
                ),
                if (!isLast) const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

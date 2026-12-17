import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/collections.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/order.dart';
import '../services/auth_service.dart';
import '../services/order_service.dart';
import '../widgets/common.dart';
import '../widgets/order_card.dart';

/// Hal dalab — notification-ka marka la taabto halkan ayuu imaanayaa.
/// Merchant (dukaankiisa) / Admin → Approve · Ship · Deliver · Reject
/// Customer → arag · Cancel (pending)
class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _s =
      FirebaseFirestore.instance.collection(Col.orders).doc(widget.orderId).snapshots();
  Map<String, dynamic> _me = const {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    AuthService.userRef().get().then((s) {
      if (mounted) setState(() => _me = s.data() ?? const {});
    });
  }

  bool _canManage(LolOrder o) {
    final role = AppConfig.isAdminEmail(AuthService.email) ? 'admin' : toStr(_me['role']);
    return role == 'admin' || (role == 'merchant' && toStr(_me['merchantId']) == o.merchantId);
  }

  Future<void> _set(LolOrder o, String status) async {
    if (status == 'cancelled' &&
        !await confirmDialog(context, title: 'Cancel order #${o.orderCode}?', yes: 'Yes, cancel', danger: true)) {
      return;
    }
    setState(() => _busy = true);
    try {
      await OrderService.setStatus(o, status);
      if (mounted) snack(context, '✅ #${o.orderCode} → ${statusLabel(status)}', ok: true);
    } catch (e) {
      if (mounted) snack(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> _actions(LolOrder o) {
    Widget btn(String l, String to, Color c) => ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: c, minimumSize: const Size(64, 48)),
          onPressed: _busy ? null : () => _set(o, to),
          child: FittedBox(child: Text(l)),
        );
    final reject = OutlinedButton(
      style: OutlinedButton.styleFrom(foregroundColor: LC.red, side: const BorderSide(color: LC.red), minimumSize: const Size(64, 48)),
      onPressed: _busy ? null : () => _set(o, 'cancelled'),
      child: const FittedBox(child: Text('Reject')),
    );
    if (_canManage(o)) {
      switch (o.status) {
        case 'pending':
          return [reject, btn('Approve', 'approved', LC.green)];
        case 'approved':
          return [reject, btn('Mark Shipped', 'shipped', LC.amber)];
        case 'shipped':
          return [btn('Mark Delivered', 'delivered', LC.burgundy)];
      }
      return const [];
    }
    if (o.status == 'pending' && o.customerId == AuthService.uid) {
      return [
        OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: LC.red, side: const BorderSide(color: LC.red)),
          onPressed: _busy
              ? null
              : () async {
                  if (await confirmDialog(context, title: 'Cancel order?', yes: 'Cancel order', danger: true)) {
                    await OrderService.cancelByCustomer(o);
                  }
                },
          child: const Text('Cancel order'),
        ),
      ];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order details')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _s,
        builder: (context, s) {
          if (s.hasError) {
            return const EmptyState(icon: Icons.lock_outline_rounded, title: 'Dalabkan ma arki kartid');
          }
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
          if (!s.data!.exists) return const EmptyState(icon: Icons.receipt_long_outlined, title: 'Dalabkan lama helin');
          final o = LolOrder.fromDoc(s.data!);
          final steps = OrderService.flow;
          final cur = o.status == 'cancelled' ? -1 : steps.indexOf(o.status);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FadeSlideIn(
                child: WhiteCard(
                  margin: EdgeInsets.zero,
                  child: Row(
                    children: [
                      for (var i = 0; i < steps.length; i++) ...[
                        Expanded(
                          child: Column(children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 400),
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i <= cur ? LC.burgundy : LC.line,
                              ),
                              child: Icon(
                                [Icons.hourglass_top_rounded, Icons.check_rounded, Icons.local_shipping_rounded, Icons.home_rounded][i],
                                size: 18,
                                color: i <= cur ? Colors.white : LC.muted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(statusLabel(steps[i]),
                                style: TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w700, color: i <= cur ? LC.burgundy : LC.muted)),
                          ]),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (o.status == 'cancelled')
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Center(child: StatusChip('cancelled')),
                ),
              const SizedBox(height: 14),
              FadeSlideIn(
                index: 1,
                child: OrderCard(o, showCustomer: _me.isNotEmpty && _canManage(o), actions: _actions(o)),
              ),
            ],
          );
        },
      ),
    );
  }
}

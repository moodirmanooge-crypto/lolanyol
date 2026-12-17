import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/order.dart';
import '../../services/order_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_card.dart';

/// ORDERS (merchant / admin): Pending → Approve → Ship → Deliver
class MerchantOrdersScreen extends StatefulWidget {
  final String? merchantId; // null = admin (dhammaan)
  const MerchantOrdersScreen({super.key, this.merchantId});

  @override
  State<MerchantOrdersScreen> createState() => _MerchantOrdersScreenState();
}

class _MerchantOrdersScreenState extends State<MerchantOrdersScreen> {
  late final Stream<List<LolOrder>> _s =
      widget.merchantId == null ? OrderService.all() : OrderService.forMerchant(widget.merchantId!);
  String _tab = 'pending';
  String _q = '';
  final Set<String> _busy = {};

  static const _tabs = {
    'pending': 'Pending',
    'active': 'Active',
    'delivered': 'Delivered',
    'cancelled': 'Cancelled',
    'all': 'All',
  };

  bool _inTab(LolOrder o) => _inTabFor(o, _tab);

  static bool _inTabFor(LolOrder o, String tab) {
    switch (tab) {
      case 'pending':
        return o.status == 'pending';
      case 'active':
        return o.status == 'approved' || o.status == 'shipped';
      case 'delivered':
        return o.status == 'delivered';
      case 'cancelled':
        return o.status == 'cancelled';
    }
    return true;
  }

  Future<void> _set(LolOrder o, String status) async {
    if (status == 'cancelled' &&
        !await confirmDialog(context, title: 'Reject / cancel order #${o.orderCode}?', yes: 'Yes, cancel', danger: true)) {
      return;
    }
    setState(() => _busy.add(o.id));
    try {
      await OrderService.setStatus(o, status);
      if (mounted) snack(context, '✅ #${o.orderCode} → ${statusLabel(status)}', ok: true);
    } catch (e) {
      if (mounted) snack(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy.remove(o.id));
    }
  }

  List<Widget> _actions(LolOrder o) {
    final busy = _busy.contains(o.id);
    ElevatedButton btn(String label, String to, Color c, IconData i) => ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: c, minimumSize: const Size(64, 46)),
          onPressed: busy ? null : () => _set(o, to),
          icon: busy
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Icon(i, size: 18),
          label: FittedBox(child: Text(label)),
        );
    final reject = OutlinedButton(
      style: OutlinedButton.styleFrom(foregroundColor: LC.red, side: const BorderSide(color: LC.red), minimumSize: const Size(64, 46)),
      onPressed: busy ? null : () => _set(o, 'cancelled'),
      child: const FittedBox(child: Text('Reject')),
    );
    switch (o.status) {
      case 'pending':
        return [reject, btn('Approve', 'approved', LC.green, Icons.check_circle_rounded)];
      case 'approved':
        return [reject, btn('Mark Shipped', 'shipped', LC.amber, Icons.local_shipping_rounded)];
      case 'shipped':
        return [btn('Mark Delivered', 'delivered', LC.burgundy, Icons.inventory_rounded)];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.merchantId == null ? 'All Orders' : 'Orders')),
      body: StreamBuilder<List<LolOrder>>(
        stream: _s,
        builder: (context, s) {
          if (s.hasError) return Center(child: Text('Error: ${s.error}'));
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
          final all = s.data!;
          final now = DateTime.now();
          final today = all.where((o) {
            final d = o.createdAt;
            return d != null && d.year == now.year && d.month == now.month && d.day == now.day && o.status != 'cancelled';
          }).toList();
          final q = _q.toLowerCase();
          final list = all.where((o) {
            if (!_inTab(o)) return false;
            if (q.isEmpty) return true;
            return o.orderCode.toLowerCase().contains(q) ||
                o.customerName.toLowerCase().contains(q) ||
                o.customerPhone.contains(q) ||
                o.merchantName.toLowerCase().contains(q) ||
                o.items.any((i) => i.name.toLowerCase().contains(q));
          }).toList();
          int count(String t) => all.where((o) => _inTabFor(o, t)).length;

          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(children: [
                _kpi(Icons.hourglass_top_rounded, '${count('pending')}', 'Pending', LC.orange),
                const SizedBox(width: 8),
                _kpi(Icons.today_rounded, '${today.length}', 'Today', LC.burgundy),
                const SizedBox(width: 8),
                _kpi(Icons.payments_rounded, money(today.fold<double>(0, (t, o) => t + o.subtotal)), "Today's sales", LC.green),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: TextField(
                onChanged: (v) => setState(() => _q = v.trim()),
                decoration: const InputDecoration(
                    isDense: true, hintText: 'Search order, customer, phone, product…', prefixIcon: Icon(Icons.search_rounded)),
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                children: _tabs.entries
                    .map((e) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('${e.value} (${count(e.key)})'),
                            selected: _tab == e.key,
                            showCheckmark: false,
                            labelStyle: TextStyle(color: _tab == e.key ? Colors.white : LC.black, fontWeight: FontWeight.w700),
                            onSelected: (_) => setState(() => _tab = e.key),
                          ),
                        ))
                    .toList(),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? EmptyState(
                      icon: Icons.inbox_rounded,
                      title: _tab == 'pending' ? 'No pending orders 🎉' : 'No orders',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
                      itemCount: list.length,
                      itemBuilder: (_, i) => FadeSlideIn(
                        index: i,
                        child: OrderCard(
                          list[i],
                          showCustomer: true,
                          showStore: widget.merchantId == null,
                          actions: _actions(list[i]),
                        ),
                      ),
                    ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _kpi(IconData i, String v, String l, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.withValues(alpha: 0.35))),
          child: Row(children: [
            Icon(i, color: c, size: 20),
            const SizedBox(width: 6),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FittedBox(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
                Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: LC.muted, fontSize: 10.5)),
              ]),
            ),
          ]),
        ),
      );
}

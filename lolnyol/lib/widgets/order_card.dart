import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/order.dart';
import 'common.dart';

/// Kaarka dalabka — customer, merchant iyo admin
class OrderCard extends StatelessWidget {
  final LolOrder o;
  final bool showCustomer;
  final bool showStore;
  final List<Widget> actions;
  const OrderCard(this.o, {super.key, this.showCustomer = false, this.showStore = true, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final isNew = o.status == 'pending' && o.createdAt != null && DateTime.now().difference(o.createdAt!).inMinutes < 30;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isNew && showCustomer ? LC.orange : LC.line, width: isNew && showCustomer ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text('#${o.orderCode}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                        if (isNew && showCustomer) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(color: LC.orange, borderRadius: BorderRadius.circular(6)),
                            child: const Text('NEW',
                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                          ),
                        ],
                      ]),
                      Text('${fmtDate(o.createdAt)}  •  ${timeAgo(o.createdAt)}',
                          style: const TextStyle(color: LC.muted, fontSize: 12)),
                    ],
                  ),
                ),
                StatusChip(o.status),
              ],
            ),
          ),
          if (showStore && o.merchantName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              child: Row(children: [
                const Icon(Icons.storefront_rounded, size: 16, color: LC.burgundy),
                const SizedBox(width: 6),
                Text(o.merchantName, style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
          if (showCustomer)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              child: Wrap(spacing: 8, runSpacing: 6, children: [
                _chip(Icons.person_rounded, o.customerName),
                if (o.customerPhone.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: o.customerPhone));
                      snack(context, '📋 ${o.customerPhone} copied');
                    },
                    child: _chip(Icons.phone_rounded, o.customerPhone),
                  ),
                _chip(o.isDelivery ? Icons.delivery_dining_rounded : Icons.storefront_rounded,
                    o.isDelivery ? 'Delivery' : 'Pickup'),
                if (o.paymentMethod.isNotEmpty) _chip(Icons.account_balance_wallet_rounded, o.paymentMethod),
              ]),
            ),
          if (showCustomer && o.isDelivery && o.address.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.location_on_rounded, size: 16, color: LC.orange),
                const SizedBox(width: 6),
                Expanded(child: Text(o.address, style: const TextStyle(fontSize: 13))),
              ]),
            ),
          if (o.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              child: Text('📝 ${o.note}', style: const TextStyle(fontSize: 12.5, color: LC.muted)),
            ),
          Container(
            margin: const EdgeInsets.fromLTRB(10, 4, 10, 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: LC.bg, borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              for (final i in o.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    NetImg(i.image, width: 42, height: 42, radius: 8),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(i.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Text('x${i.qty}', style: const TextStyle(color: LC.muted, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 10),
                    Text(money(i.total), style: const TextStyle(fontWeight: FontWeight.w800)),
                  ]),
                ),
              const Divider(height: 16),
              if (o.deliveryFee > 0)
                Row(children: [
                  const Expanded(child: Text('Delivery fee', style: TextStyle(color: LC.muted))),
                  Text(money(o.deliveryFee)),
                ]),
              Row(children: [
                Expanded(child: Text('${o.qty} item${o.qty == 1 ? '' : 's'}', style: const TextStyle(color: LC.muted))),
                const Text('TOTAL  ', style: TextStyle(fontWeight: FontWeight.w700)),
                Text(money(o.total),
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: LC.burgundy)),
              ]),
            ]),
          ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
              child: Row(children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: actions[i]),
                ]
              ]),
            ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: LC.burgundySoft, borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: LC.burgundy),
          const SizedBox(width: 4),
          Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}

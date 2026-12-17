import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/collections.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/auth_service.dart';
import '../../services/cart_service.dart';
import '../../services/order_service.dart';
import '../../widgets/common.dart';
import 'orders_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Cart')),
      body: StreamBuilder<List<CartItem>>(
        stream: CartService.stream(),
        builder: (context, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
          final items = s.data!;
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Cart-ku waa madhan yahay',
              subtitle: 'Bilow wax iibsi — wax kasta hal meel.',
              action: SizedBox(
                width: 200,
                child: ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Continue shopping')),
              ),
            );
          }
          final byStore = <String, List<CartItem>>{};
          for (final i in items) {
            byStore.putIfAbsent(i.merchantName.isEmpty ? i.merchantId : i.merchantName, () => []).add(i);
          }
          final subtotal = items.fold<double>(0, (t, i) => t + i.total);
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final e in byStore.entries) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, top: 4),
                        child: Row(children: [
                          const Icon(Icons.storefront_rounded, size: 18, color: LC.burgundy),
                          const SizedBox(width: 6),
                          Text(e.key, style: const TextStyle(fontWeight: FontWeight.w900)),
                        ]),
                      ),
                      for (final i in e.value) _CartRow(i),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              SafeArea(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: LC.line))),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${items.fold<int>(0, (t, i) => t + i.qty)} items',
                                style: const TextStyle(color: LC.muted)),
                            Text(money(subtotal), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 180,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: LC.orange),
                          onPressed: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => CheckoutScreen(items: items))),
                          child: const Text('Checkout'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CartRow extends StatelessWidget {
  final CartItem i;
  const _CartRow(this.i);

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: LC.line)),
        child: Row(
          children: [
            NetImg(i.image, width: 72, height: 72, radius: 12),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(i.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(money(i.price), style: const TextStyle(fontWeight: FontWeight.w900, color: LC.burgundy)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                InkWell(
                  onTap: () => CartService.remove(i.productId),
                  child: const Icon(Icons.delete_outline_rounded, color: LC.muted, size: 20),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: LC.line)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    InkWell(
                      onTap: () => CartService.setQty(i.productId, i.qty - 1),
                      child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.remove_rounded, size: 16)),
                    ),
                    Text('${i.qty}', style: const TextStyle(fontWeight: FontWeight.w900)),
                    InkWell(
                      onTap: () => CartService.setQty(i.productId, i.qty + 1),
                      child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.add_rounded, size: 16)),
                    ),
                  ]),
                ),
              ],
            ),
          ],
        ),
      );
}

class CheckoutScreen extends StatefulWidget {
  final List<CartItem> items;
  const CheckoutScreen({super.key, required this.items});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _note = TextEditingController();
  String _delivery = 'delivery';
  String _pay = AppConfig.paymentMethods.first;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    AuthService.userRef().get().then((s) {
      final d = s.data() ?? {};
      if (!mounted) return;
      _name.text = toStr(d['name']);
      _phone.text = toStr(d['phone']);
      _address.text = [toStr(d['address']), toStr(d['city'])].where((e) => e.isNotEmpty).join(', ');
    });
  }

  int get _stores => widget.items.map((i) => i.merchantId).toSet().length;

  Future<void> _place() async {
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty) return snack(context, 'Geli magaca iyo telefoonka');
    if (_delivery == 'delivery' && _address.text.trim().isEmpty) return snack(context, 'Geli cinwaanka');
    setState(() => _busy = true);
    try {
      final code = await OrderService.checkout(
        items: widget.items,
        name: _name.text,
        phone: _phone.text,
        address: _delivery == 'delivery' ? _address.text : 'Self Pickup',
        deliveryType: _delivery,
        paymentMethod: _pay,
        note: _note.text,
      );
      // cinwaanka kaydi mar dambe
      AuthService.userRef().set({'phone': _phone.text.trim(), if (_delivery == 'delivery') 'address': _address.text.trim()},
          SetOptions(merge: true));
      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (d) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircleAvatar(
              radius: 36,
              backgroundColor: LC.green,
              child: Icon(Icons.check_rounded, color: Colors.white, size: 44),
            ),
            const SizedBox(height: 14),
            const Text('Order placed! 🎉', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text('#$code', style: const TextStyle(color: LC.orange, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('Ganacsadaha ayaa hadda aqbali doona dalabkaaga.', textAlign: TextAlign.center),
          ]),
          actions: [
            ElevatedButton(onPressed: () => Navigator.pop(d), child: const Text('View my orders')),
          ],
        ),
      );
      if (!mounted) return;
      final nav = Navigator.of(context);
      nav.popUntil((r) => r.isFirst);
      nav.push(MaterialPageRoute(builder: (_) => const OrdersScreen()));
    } catch (e) {
      if (mounted) snack(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = widget.items.fold<double>(0, (t, i) => t + i.total);
    final fee = _delivery == 'delivery' ? AppConfig.deliveryFee * _stores : 0.0;
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          WhiteCard(
            margin: EdgeInsets.zero,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Delivery', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'delivery', label: Text('Delivery'), icon: Icon(Icons.delivery_dining_rounded)),
                  ButtonSegment(value: 'pickup', label: Text('Pickup'), icon: Icon(Icons.storefront_rounded)),
                ],
                selected: {_delivery},
                onSelectionChanged: (v) => setState(() => _delivery = v.first),
              ),
              const SizedBox(height: 12),
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name')),
              const SizedBox(height: 10),
              TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone')),
              if (_delivery == 'delivery') ...[
                const SizedBox(height: 10),
                TextField(
                    controller: _address,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Address (degmo, xaafad, calaamad)')),
              ],
              const SizedBox(height: 10),
              TextField(controller: _note, decoration: const InputDecoration(labelText: 'Note (optional)')),
            ]),
          ),
          const SizedBox(height: 12),
          WhiteCard(
            margin: EdgeInsets.zero,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 6),
              for (final m in AppConfig.paymentMethods)
                RadioListTile<String>(
                  value: m,
                  groupValue: _pay,
                  activeColor: LC.orange,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(m, style: const TextStyle(fontWeight: FontWeight.w700)),
                  onChanged: (v) => setState(() => _pay = v!),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          WhiteCard(
            margin: EdgeInsets.zero,
            child: Column(children: [
              _row('Subtotal', money(subtotal)),
              _row('Delivery fee${_stores > 1 ? ' ($_stores stores)' : ''}', money(fee)),
              const Divider(height: 20),
              _row('Total', money(subtotal + fee), bold: true),
            ]),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: LC.orange),
            onPressed: _busy ? null : _place,
            child: _busy
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : Text('Place Order • ${money(subtotal + fee)}'),
          ),
        ],
      ),
    );
  }

  Widget _row(String l, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(l, style: TextStyle(color: bold ? LC.black : LC.muted, fontWeight: bold ? FontWeight.w900 : FontWeight.w500))),
          Text(v, style: TextStyle(fontWeight: FontWeight.w900, fontSize: bold ? 20 : 14, color: bold ? LC.burgundy : LC.black)),
        ]),
      );
}

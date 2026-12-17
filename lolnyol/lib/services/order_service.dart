import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../core/utils.dart';
import '../models/order.dart';
import 'auth_service.dart';
import 'cart_service.dart';

/// Order flow:  pending → approved → shipped → delivered   (ama cancelled)
///  • approved: wallet-ka merchant-ka = subtotal − commission (hal mar)
///  • cancelled kadib approved: lacagta dib ayaa looga jarayaa wallet-ka
class OrderService {
  OrderService._();
  static final _db = FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get col => _db.collection(Col.orders);

  static const flow = ['pending', 'approved', 'shipped', 'delivered'];

  static List<LolOrder> _sorted(QuerySnapshot<Map<String, dynamic>> s) {
    final l = s.docs.map(LolOrder.fromDoc).toList();
    l.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
    return l;
  }

  static Stream<List<LolOrder>> mine() {
    if (!AuthService.isLoggedIn) return Stream.value(const []);
    return col.where('customerId', isEqualTo: AuthService.uid).snapshots().map(_sorted);
  }

  static Stream<List<LolOrder>> forMerchant(String merchantId) =>
      col.where('merchantId', isEqualTo: merchantId).snapshots().map(_sorted);

  static Stream<List<LolOrder>> all({int limit = 300}) =>
      col.orderBy('createdAt', descending: true).limit(limit).snapshots().map(_sorted);

  /// Cart → hal dalab ganacsade kasta (isku groupCode)
  static Future<String> checkout({
    required List<CartItem> items,
    required String name,
    required String phone,
    required String address,
    required String deliveryType,
    required String paymentMethod,
    String note = '',
  }) async {
    if (items.isEmpty) throw 'Cart-ku waa madhan yahay';
    final byMerchant = <String, List<CartItem>>{};
    for (final i in items) {
      byMerchant.putIfAbsent(i.merchantId, () => []).add(i);
    }
    final group = newOrderCode();
    final batch = _db.batch();
    var n = 0;
    for (final e in byMerchant.entries) {
      n++;
      final list = e.value;
      final subtotal = list.fold<double>(0, (s, i) => s + i.total);
      final fee = deliveryType == 'delivery' ? AppConfig.deliveryFee : 0.0;
      final ref = col.doc();
      final code = byMerchant.length == 1 ? group : '$group-$n';
      batch.set(ref, {
        'orderCode': code,
        'groupCode': group,
        'customerId': AuthService.uid,
        'customerName': name.trim(),
        'customerPhone': phone.trim(),
        'address': address.trim(),
        'deliveryType': deliveryType,
        'paymentMethod': paymentMethod,
        'paymentStatus': paymentMethod == 'Cash on Delivery' ? 'cod' : 'unpaid',
        'note': note.trim(),
        'merchantId': e.key,
        'merchantName': list.first.merchantName,
        'items': list
            .map((i) => OrderItem(i.productId, i.name, i.image, i.price, i.qty).toMap())
            .toList(),
        'itemCount': list.fold<int>(0, (s, i) => s + i.qty),
        'subtotal': subtotal,
        'deliveryFee': fee,
        'total': subtotal + fee,
        'status': 'pending',
        'credited': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection(Col.notifications).doc(), {
        'toMerchantId': e.key,
        'title': '🛒 New Order #$code',
        'body': '${name.trim()} • ${list.length} item(s) • ${money(subtotal + fee)}',
        'orderId': ref.id,
        'type': 'order',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      for (final i in list) {
        batch.delete(CartService.itemRef(i.productId));
      }
    }
    await batch.commit();
    return group;
  }

  /// Merchant / Admin: beddel xaaladda dalabka
  static Future<void> setStatus(LolOrder o, String status) async {
    final oref = col.doc(o.id);
    final mref = _db.collection(Col.merchants).doc(o.merchantId);
    await _db.runTransaction((tx) async {
      final os = await tx.get(oref);
      final ms = await tx.get(mref);
      final od = os.data() ?? {};
      final credited = od['credited'] == true;
      final upd = <String, dynamic>{
        'status': status,
        '${status}At': FieldValue.serverTimestamp(),
      };
      if ((status == 'approved' || status == 'shipped' || status == 'delivered') && !credited) {
        final commission = toNum(ms.data()?['commission'] ?? AppConfig.defaultCommission);
        final sub = toNum(od['subtotal']);
        final fee = double.parse((sub * commission / 100).toStringAsFixed(2));
        final net = sub - fee;
        tx.update(mref, {
          'wallet': FieldValue.increment(net),
          'totalSales': FieldValue.increment(sub),
          'commissionEarned': FieldValue.increment(fee),
          'totalOrders': FieldValue.increment(1),
          'lastWalletUpdate': FieldValue.serverTimestamp(),
        });
        upd['credited'] = true;
        upd['commissionAmount'] = fee;
        upd['merchantNet'] = net;
      }
      if (status == 'cancelled' && credited) {
        final net = toNum(od['merchantNet']);
        final fee = toNum(od['commissionAmount']);
        tx.update(mref, {
          'wallet': FieldValue.increment(-net),
          'totalSales': FieldValue.increment(-toNum(od['subtotal'])),
          'commissionEarned': FieldValue.increment(-fee),
          'totalOrders': FieldValue.increment(-1),
        });
        upd['credited'] = false;
      }
      if (status == 'delivered' && od['paymentStatus'] == 'cod') upd['paymentStatus'] = 'paid';
      tx.update(oref, upd);
    });
    await _db.collection(Col.notifications).add({
      'toUserId': o.customerId,
      'title': 'Order #${o.orderCode} — ${statusLabel(status)}',
      'body': _customerMsg(status, o.merchantName),
      'orderId': o.id,
      'type': 'order_status',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static String _customerMsg(String s, String store) {
    switch (s) {
      case 'approved':
        return '$store ayaa aqbalay dalabkaaga ✅';
      case 'shipped':
        return 'Dalabkaagu waa soo socdaa 🚚';
      case 'delivered':
        return 'Dalabkaaga waa la gaarsiiyay 🎉 Mahadsanid!';
      case 'cancelled':
        return 'Dalabkaaga waa la joojiyay';
    }
    return 'Xaaladda dalabkaaga waa la beddelay';
  }

  /// Customer: kaliya pending → cancelled
  static Future<void> cancelByCustomer(LolOrder o) =>
      col.doc(o.id).update({'status': 'cancelled', 'cancelledAt': FieldValue.serverTimestamp(), 'cancelledBy': 'customer'});
}

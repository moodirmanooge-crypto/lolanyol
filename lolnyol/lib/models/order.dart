import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils.dart';

class OrderItem {
  final String productId, name, image;
  final double price;
  final int qty;
  OrderItem(this.productId, this.name, this.image, this.price, this.qty);
  double get total => price * qty;

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
        toStr(m['productId']),
        toStr(m['name']),
        toStr(m['image']),
        toNum(m['price']),
        toNum(m['qty']).toInt() == 0 ? 1 : toNum(m['qty']).toInt(),
      );

  Map<String, dynamic> toMap() =>
      {'productId': productId, 'name': name, 'image': image, 'price': price, 'qty': qty};
}

class LolOrder {
  final String id;
  final String orderCode;
  final String customerId, customerName, customerPhone, address;
  final String deliveryType, paymentMethod, note;
  final String merchantId, merchantName;
  final List<OrderItem> items;
  final double subtotal, deliveryFee, total;
  final String status;
  final DateTime? createdAt;
  final Map<String, dynamic> raw;

  LolOrder({
    required this.id,
    required this.orderCode,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.address,
    required this.deliveryType,
    required this.paymentMethod,
    required this.note,
    required this.merchantId,
    required this.merchantName,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.status,
    required this.createdAt,
    required this.raw,
  });

  int get qty => items.fold(0, (s, i) => s + i.qty);
  bool get isDelivery => deliveryType == 'delivery';

  factory LolOrder.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final items = (d['items'] is List)
        ? (d['items'] as List).whereType<Map>().map((m) => OrderItem.fromMap(Map<String, dynamic>.from(m))).toList()
        : <OrderItem>[];
    return LolOrder(
      id: doc.id,
      orderCode: toStr(d['orderCode']).isEmpty ? doc.id.substring(0, 8).toUpperCase() : toStr(d['orderCode']),
      customerId: toStr(d['customerId']),
      customerName: toStr(d['customerName']).isEmpty ? 'Customer' : toStr(d['customerName']),
      customerPhone: toStr(d['customerPhone']),
      address: toStr(d['address']),
      deliveryType: toStr(d['deliveryType']).isEmpty ? 'delivery' : toStr(d['deliveryType']),
      paymentMethod: toStr(d['paymentMethod']),
      note: toStr(d['note']),
      merchantId: toStr(d['merchantId']),
      merchantName: toStr(d['merchantName']),
      items: items,
      subtotal: toNum(d['subtotal']),
      deliveryFee: toNum(d['deliveryFee']),
      total: toNum(d['total']),
      status: toStr(d['status']).isEmpty ? 'pending' : toStr(d['status']).toLowerCase(),
      createdAt: toDate(d['createdAt']),
      raw: d,
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils.dart';

class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final double? oldPrice; // qiimihii hore → Deals
  final List<String> images;
  final String merchantId;
  final String merchantName;
  final String category;
  final String subCategory;
  final bool isAvailable;
  final bool isFlashDeal;
  final int stock;
  final int sold;
  final DateTime? createdAt;
  final Map<String, dynamic> raw;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.oldPrice,
    required this.images,
    required this.merchantId,
    required this.merchantName,
    required this.category,
    required this.subCategory,
    required this.isAvailable,
    required this.isFlashDeal,
    required this.stock,
    required this.sold,
    required this.createdAt,
    required this.raw,
  });

  String get image => images.isNotEmpty ? images.first : '';
  bool get hasDiscount => oldPrice != null && oldPrice! > price && oldPrice! > 0;
  int get discountPct => hasDiscount ? (((oldPrice! - price) / oldPrice!) * 100).round() : 0;

  factory Product.fromMap(String id, Map<String, dynamic> d) {
    final imgs = <String>[];
    if (d['images'] is List) {
      imgs.addAll((d['images'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty));
    }
    if (imgs.isEmpty && toStr(d['image']).isNotEmpty) imgs.add(toStr(d['image']));
    final old = toNum(d['oldPrice']);
    return Product(
      id: id,
      name: toStr(d['name']),
      description: toStr(d['description']),
      price: toNum(d['price']),
      oldPrice: old > 0 ? old : null,
      images: imgs,
      merchantId: toStr(d['merchantId']),
      merchantName: toStr(d['merchantName']),
      category: toStr(d['category']),
      subCategory: toStr(d['subCategory']),
      isAvailable: d['isAvailable'] != false,
      isFlashDeal: d['isFlashDeal'] == true,
      stock: toNum(d['stock']).toInt(),
      sold: toNum(d['sold']).toInt(),
      createdAt: toDate(d['createdAt']),
      raw: d,
    );
  }

  factory Product.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Product.fromMap(doc.id, doc.data() ?? const {});

  /// Xogta yar ee lagu kaydiyo cart / wishlist
  Map<String, dynamic> snapshot() => {
        'productId': id,
        'name': name,
        'price': price,
        'oldPrice': oldPrice,
        'image': image,
        'merchantId': merchantId,
        'merchantName': merchantName,
        'category': category,
      };
}

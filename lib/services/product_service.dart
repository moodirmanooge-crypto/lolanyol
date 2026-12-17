import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../core/collections.dart';
import '../models/product.dart';

class ProductService {
  ProductService._();
  static final _db = FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get col => _db.collection(Col.products);

  static List<Product> _map(QuerySnapshot<Map<String, dynamic>> s) => s.docs
      .map(Product.fromDoc)
      .where((p) => p.raw['deleted'] != true)
      .toList();

  static void _sortNew(List<Product> l) => l.sort((a, b) =>
      (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));

  /// Alaabta ugu dambeysay (Home / Search)
  static Stream<List<Product>> latest({int limit = 80}) =>
      col.orderBy('createdAt', descending: true).limit(limit).snapshots().map(_map);

  static Stream<List<Product>> byCategory(String category) =>
      col.where('category', isEqualTo: category).snapshots().map((s) {
        final l = _map(s);
        _sortNew(l);
        return l;
      });

  static Stream<List<Product>> byMerchant(String merchantId) =>
      col.where('merchantId', isEqualTo: merchantId).snapshots().map((s) {
        final l = _map(s);
        _sortNew(l);
        return l;
      });

  static Stream<Product?> one(String id) =>
      col.doc(id).snapshots().map((s) => s.exists ? Product.fromDoc(s) : null);

  /// Sawir → Storage (lolnyol_product_images/{merchantId}/...)
  static Future<String> uploadImage(String merchantId, Uint8List bytes, int i) async {
    final ref = FirebaseStorage.instance
        .ref()
        .child(StorageDir.products)
        .child(merchantId)
        .child('${DateTime.now().millisecondsSinceEpoch}_$i.jpg');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }

  static Future<String> save({String? id, required Map<String, dynamic> data}) async {
    if (id == null) {
      final doc = await col.add({
        ...data,
        'sold': 0,
        'rating': 0,
        'deleted': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return doc.id;
    }
    await col.doc(id).update({...data, 'updatedAt': FieldValue.serverTimestamp()});
    return id;
  }

  static Future<void> setAvailable(String id, bool v) => col.doc(id).update({'isAvailable': v});

  static Future<void> delete(String id) => col.doc(id).delete();
}

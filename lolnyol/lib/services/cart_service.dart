import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../core/utils.dart';
import '../models/product.dart';
import 'auth_service.dart';

class CartItem {
  final String productId, name, image, merchantId, merchantName;
  final double price;
  final int qty;
  CartItem(this.productId, this.name, this.image, this.merchantId, this.merchantName, this.price, this.qty);
  double get total => price * qty;

  factory CartItem.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    return CartItem(
      d.id,
      toStr(m['name']),
      toStr(m['image']),
      toStr(m['merchantId']),
      toStr(m['merchantName']),
      toNum(m['price']),
      toNum(m['qty']).toInt(),
    );
  }
}

class CartService {
  CartService._();
  static final _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> _cart() =>
      _db.collection(Col.carts).doc(AuthService.uid).collection(Col.cartItems);

  static CollectionReference<Map<String, dynamic>> _wish() =>
      _db.collection(Col.wishlists).doc(AuthService.uid).collection(Col.wishlistItems);

  // ── CART ──
  static Stream<List<CartItem>> stream() {
    if (!AuthService.isLoggedIn) return Stream.value(const []);
    return _cart().snapshots().map((s) => s.docs.map(CartItem.fromDoc).toList());
  }

  static Stream<int> count() => stream().map((l) => l.fold<int>(0, (s, i) => s + i.qty));

  static Future<void> add(Product p, {int qty = 1}) async {
    final ref = _cart().doc(p.id);
    await _db.runTransaction((tx) async {
      final s = await tx.get(ref);
      final cur = s.exists ? toNum(s.data()?['qty']).toInt() : 0;
      tx.set(ref, {
        ...p.snapshot(),
        'qty': cur + qty,
        'addedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> setQty(String productId, int qty) async {
    if (qty <= 0) return _cart().doc(productId).delete();
    return _cart().doc(productId).update({'qty': qty});
  }

  static Future<void> remove(String productId) => _cart().doc(productId).delete();

  static DocumentReference<Map<String, dynamic>> itemRef(String productId) => _cart().doc(productId);

  // ── WISHLIST ──
  static Stream<Set<String>> wishIds() {
    if (!AuthService.isLoggedIn) return Stream.value(<String>{});
    return _wish().snapshots().map((s) => s.docs.map((d) => d.id).toSet());
  }

  static Stream<List<Map<String, dynamic>>> wishItems() {
    if (!AuthService.isLoggedIn) return Stream.value(const []);
    return _wish().snapshots().map((s) => s.docs.map((d) => {...d.data(), 'productId': d.id}).toList());
  }

  static Future<void> toggleWish(Product p, bool on) =>
      on ? _wish().doc(p.id).set({...p.snapshot(), 'addedAt': FieldValue.serverTimestamp()}) : _wish().doc(p.id).delete();
}

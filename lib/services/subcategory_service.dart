import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';

class Subcategory {
  final String id;
  final String name;
  final int order;
  Subcategory(this.id, this.name, this.order);
}

/// Qaybaha ganacsade kasta: lolnyol_merchants/{id}/lolnyol_subcategories
class SubcategoryService {
  SubcategoryService._();
  static final _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> _col(String mid) =>
      _db.collection(Col.merchants).doc(mid).collection(Col.subcategories);

  static String clean(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');
  static String key(String s) => clean(s).toLowerCase();
  static bool same(String a, String b) => key(a) == key(b);

  static Stream<List<Subcategory>> stream(String mid) => _col(mid).snapshots().map((s) {
        final l = s.docs
            .map((d) => Subcategory(d.id, (d.data()['name'] ?? '').toString(), ((d.data()['order'] ?? 0) as num).toInt()))
            .where((x) => clean(x.name).isNotEmpty)
            .toList();
        l.sort((a, b) => a.order.compareTo(b.order));
        return l;
      });

  /// null = guul, string = qalad
  static Future<String?> add(String mid, String name) async {
    final n = clean(name);
    if (n.isEmpty) return 'Magac geli';
    final all = await _col(mid).get();
    if (all.docs.any((d) => same((d.data()['name'] ?? '').toString(), n))) {
      return '"$n" horay ayay u jirtay';
    }
    await _col(mid).add({'name': n, 'order': all.docs.length, 'createdAt': FieldValue.serverTimestamp()});
    return null;
  }

  static Future<String?> rename(String mid, Subcategory s, String name) async {
    final n = clean(name);
    if (n.isEmpty) return 'Magac geli';
    await _col(mid).doc(s.id).update({'name': n});
    final ps = await _db.collection(Col.products).where('merchantId', isEqualTo: mid).get();
    final b = _db.batch();
    for (final p in ps.docs) {
      if (same((p.data()['subCategory'] ?? '').toString(), s.name)) b.update(p.reference, {'subCategory': n});
    }
    await b.commit();
    return null;
  }

  static Future<void> remove(String mid, Subcategory s) async {
    await _col(mid).doc(s.id).delete();
    final ps = await _db.collection(Col.products).where('merchantId', isEqualTo: mid).get();
    final b = _db.batch();
    for (final p in ps.docs) {
      if (same((p.data()['subCategory'] ?? '').toString(), s.name)) b.update(p.reference, {'subCategory': ''});
    }
    await b.commit();
  }

  static Future<void> reorder(String mid, List<Subcategory> list) async {
    final b = _db.batch();
    for (var i = 0; i < list.length; i++) {
      b.update(_col(mid).doc(list[i].id), {'order': i});
    }
    await b.commit();
  }

  static Future<void> setProduct(String productId, String sub) =>
      _db.collection(Col.products).doc(productId).update({'subCategory': clean(sub)});

  /// Tabs-ka dukaanka: tartibka merchant-ka + kuwa alaabta ku jira
  static List<String> tabsFor(List<Subcategory> subs, List<String> productSubs) {
    final out = <String>[];
    for (final s in subs) {
      if (!out.any((o) => same(o, s.name))) out.add(clean(s.name));
    }
    for (final p in productSubs) {
      final c = clean(p);
      if (c.isNotEmpty && !out.any((o) => same(o, c))) out.add(c);
    }
    return out;
  }
}

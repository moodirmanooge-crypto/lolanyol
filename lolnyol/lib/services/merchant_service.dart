import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../core/categories.dart';
import '../core/collections.dart';
import '../core/utils.dart';
import 'auth_service.dart';
import 'subcategory_service.dart';

class MerchantService {
  MerchantService._();
  static final _db = FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get col => _db.collection(Col.merchants);

  static Stream<Map<String, dynamic>> stream(String id) =>
      col.doc(id).snapshots().map((s) => {...?s.data(), 'id': s.id, '_exists': s.exists});

  static Stream<List<Map<String, dynamic>>> all() => col.snapshots().map((s) {
        final l = s.docs.map((d) => {...d.data(), 'id': d.id}).toList();
        l.sort((a, b) => (toDate(b['createdAt']) ?? DateTime(2000)).compareTo(toDate(a['createdAt']) ?? DateTime(2000)));
        return l;
      });

  /// Dukaamada la ansixiyay ee customer-ku arko
  static Stream<List<Map<String, dynamic>>> active({String? category}) {
    Query<Map<String, dynamic>> q = col;
    if (category != null) q = q.where('category', isEqualTo: category);
    return q.snapshots().map((s) => s.docs
        .map((d) => {...d.data(), 'id': d.id})
        .where((m) => toStr(m['status']).isEmpty || m['status'] == 'approved')
        .toList());
  }

  /// A1234 — xaraf + 4 lambar
  static Future<String> generateCode() async {
    final r = Random();
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    for (var i = 0; i < 20; i++) {
      final code = '${letters[r.nextInt(letters.length)]}${1000 + r.nextInt(9000)}';
      final s = await col.doc(code).get();
      if (!s.exists) return code;
    }
    return 'M${DateTime.now().millisecondsSinceEpoch % 100000}';
  }

  /// ADMIN: diiwaangeli ganacsade cusub
  ///  1) Auth account (secondary app → admin-ku ma baxayo)
  ///  2) lolnyol_merchants/{code}
  ///  3) lolnyol_users/{uid}  role = merchant
  ///  4) subcategories bilow ah
  static Future<void> register({
    required String code,
    required String password,
    required Map<String, dynamic> data,
    List<String> seedSubcategories = const [],
  }) async {
    final c = code.trim().toUpperCase();
    if ((await col.doc(c).get()).exists) throw 'Code-kan $c horay ayuu u jiray';

    FirebaseApp helper;
    try {
      helper = Firebase.app('lolnyol_admin_helper');
    } catch (_) {
      helper = await Firebase.initializeApp(name: 'lolnyol_admin_helper', options: Firebase.app().options);
    }
    final auth = FirebaseAuth.instanceFor(app: helper);
    final cred = await auth.createUserWithEmailAndPassword(
        email: AuthService.merchantEmail(c), password: password);
    final uid = cred.user!.uid;
    await auth.signOut();

    final batch = _db.batch();
    batch.set(col.doc(c), {
      ...data,
      'code': c,
      'uid': uid,
      'loginEmail': AuthService.merchantEmail(c),
      'role': 'merchant',
      'status': 'approved',
      'approved': true,
      'wallet': 0,
      'totalSales': 0,
      'totalWithdrawn': 0,
      'commissionEarned': 0,
      'totalOrders': 0,
      'isClosed': false,
      'rating': 0,
      'createdBy': AuthService.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    // lolnyol_users/{email} — ID-gu waa email-ka login-ka (a1234@merchant.lolnyol.app)
    batch.set(_db.collection(Col.users).doc(AuthService.merchantEmail(c)), {
      'uid': uid,
      'role': 'merchant',
      'merchantId': c,
      'name': toStr(data['name']),
      'email': AuthService.merchantEmail(c),
      'contactEmail': toStr(data['email']),
      'phone': toStr(data['merchantPhone']),
      'createdAt': FieldValue.serverTimestamp(),
    });
    var i = 0;
    for (final s in seedSubcategories) {
      batch.set(col.doc(c).collection(Col.subcategories).doc(), {
        'name': SubcategoryService.clean(s),
        'order': i++,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  static List<String> defaultSubs(String category) => categoryById(category).subs;

  static Future<void> update(String id, Map<String, dynamic> data) => col.doc(id).update(data);

  static Future<void> setClosed(String id, bool closed) => col.doc(id).update({
        'isClosed': closed,
        if (closed) 'closedAt': FieldValue.serverTimestamp(),
      });

  static Future<String> uploadImage(String id, Uint8List bytes, {String name = 'logo'}) async {
    final ref = FirebaseStorage.instance.ref().child(StorageDir.merchants).child('${id}_$name.jpg');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }

  // ── WITHDRAW ──
  static Stream<List<Map<String, dynamic>>> withdrawals({String? merchantId}) {
    Query<Map<String, dynamic>> q = _db.collection(Col.withdrawals);
    if (merchantId != null) q = q.where('merchantId', isEqualTo: merchantId);
    return q.snapshots().map((s) {
      final l = s.docs.map((d) => {...d.data(), 'id': d.id}).toList();
      l.sort((a, b) => (toDate(b['createdAt']) ?? DateTime.now()).compareTo(toDate(a['createdAt']) ?? DateTime.now()));
      return l;
    });
  }

  static Future<void> requestWithdraw({
    required String merchantId,
    required String merchantName,
    required double amount,
    required String phone,
    required String method,
  }) async {
    final m = await col.doc(merchantId).get();
    final wallet = toNum(m.data()?['wallet']);
    final pending = await _db
        .collection(Col.withdrawals)
        .where('merchantId', isEqualTo: merchantId)
        .get();
    final pendingSum = pending.docs
        .where((d) => d.data()['status'] == 'pending')
        .fold<double>(0, (s, d) => s + toNum(d.data()['amount']));
    if (amount <= 0) throw 'Geli lacag sax ah';
    if (amount > wallet - pendingSum) {
      throw 'Lacagta la heli karo waa ${money(wallet - pendingSum)}';
    }
    await _db.collection(Col.withdrawals).add({
      'merchantId': merchantId,
      'merchantName': merchantName,
      'amount': amount,
      'phone': phone.trim(),
      'method': method,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// ADMIN: aqbal → wallet-ka ka jar
  static Future<void> approveWithdraw(Map<String, dynamic> w) async {
    final wref = _db.collection(Col.withdrawals).doc(w['id']);
    final mref = col.doc(toStr(w['merchantId']));
    await _db.runTransaction((tx) async {
      final ws = await tx.get(wref);
      final ms = await tx.get(mref);
      if (ws.data()?['status'] != 'pending') throw 'Codsigan horay ayaa loo xalliyay';
      final amount = toNum(ws.data()?['amount']);
      final wallet = toNum(ms.data()?['wallet']);
      if (amount > wallet) throw 'Wallet-ka ganacsadaha kuma filna (${money(wallet)})';
      tx.update(mref, {
        'wallet': FieldValue.increment(-amount),
        'totalWithdrawn': FieldValue.increment(amount),
        'lastWithdrawAmount': amount,
        'lastWithdrawAt': FieldValue.serverTimestamp(),
      });
      tx.update(wref, {
        'status': 'completed',
        'approvedAt': FieldValue.serverTimestamp(),
        'approvedBy': AuthService.uid,
      });
    });
    await _db.collection(Col.notifications).add({
      'toMerchantId': w['merchantId'],
      'title': '💰 Lacagtaada waa la bixiyay',
      'body': '${money(toNum(w['amount']))} → ${w['phone']}',
      'type': 'payout',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> rejectWithdraw(Map<String, dynamic> w, String reason) =>
      _db.collection(Col.withdrawals).doc(w['id']).update({
        'status': 'rejected',
        'reason': reason,
        'rejectedAt': FieldValue.serverTimestamp(),
      });

  // ── NOTIFICATIONS ──
  static Stream<List<Map<String, dynamic>>> notifications({String? merchantId, String? userId}) {
    final q = merchantId != null
        ? _db.collection(Col.notifications).where('toMerchantId', isEqualTo: merchantId)
        : _db.collection(Col.notifications).where('toUserId', isEqualTo: userId);
    return q.snapshots().map((s) {
      final l = s.docs.map((d) => {...d.data(), 'id': d.id}).toList();
      l.sort((a, b) => (toDate(b['createdAt']) ?? DateTime.now()).compareTo(toDate(a['createdAt']) ?? DateTime.now()));
      return l;
    });
  }

  static Future<void> markRead(List<Map<String, dynamic>> list) async {
    final unread = list.where((n) => n['read'] != true).toList();
    if (unread.isEmpty) return;
    final b = _db.batch();
    for (final n in unread) {
      b.update(_db.collection(Col.notifications).doc(n['id']), {'read': true});
    }
    await b.commit();
  }
}

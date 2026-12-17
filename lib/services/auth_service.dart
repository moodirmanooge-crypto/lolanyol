import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../core/collections.dart';
import '../core/utils.dart';
import 'push_service.dart';

/// LOLNYOL — hal login, saddex door:
///   • ADMIN    → email-ka ku jira AppConfig.adminEmails  → role: admin (si toos ah)
///   • MERCHANT → Merchant Code (A1234) + Password       → role: merchant
///   • CUSTOMER → qof kasta oo kale oo email ku diiwaangeliya → role: customer
///
/// Database: lolnyol_users/{email}  ← ID-ga document-ku waa EMAIL-ka qofka
class AuthService {
  AuthService._();
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  static User? get user => _auth.currentUser;
  static String get uid => _auth.currentUser?.uid ?? '';
  static String get email => (_auth.currentUser?.email ?? '').trim().toLowerCase();
  static bool get isLoggedIn => _auth.currentUser != null;

  /// lolnyol_users/{email}
  static DocumentReference<Map<String, dynamic>> userRef([String? mail]) =>
      _db.collection(Col.users).doc((mail ?? email).trim().toLowerCase());

  static Stream<Map<String, dynamic>> userStream() =>
      userRef().snapshots().map((s) => s.data() ?? <String, dynamic>{});

  static String merchantEmail(String code) =>
      '${code.trim().toLowerCase()}@${AppConfig.merchantEmailDomain}';

  static bool isMerchantEmail(String e) => e.toLowerCase().endsWith('@${AppConfig.merchantEmailDomain}');

  /// Hubi in lolnyol_users/{email} jiro, doorkiisuna sax yahay.
  static Future<void> ensureProfile({String name = '', String phone = ''}) async {
    final u = _auth.currentUser;
    if (u == null) return;
    final mail = email;
    final ref = userRef(mail);
    final s = await ref.get();
    final d = s.data() ?? {};
    final isAdmin = AppConfig.isAdminEmail(mail);

    if (!s.exists) {
      await ref.set({
        'uid': u.uid,
        'email': mail,
        'name': name.trim().isNotEmpty ? name.trim() : (u.displayName ?? ''),
        'phone': phone.trim(),
        'role': isAdmin ? 'admin' : 'customer',
        'address': '',
        'city': '',
        'createdAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      });
      return;
    }
    final upd = <String, dynamic>{'lastLoginAt': FieldValue.serverTimestamp(), 'uid': u.uid};
    if (isAdmin && d['role'] != 'admin') upd['role'] = 'admin';
    await ref.set(upd, SetOptions(merge: true));
  }

  static Future<void> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final e = email.trim().toLowerCase();
    if (isMerchantEmail(e)) throw 'Email-kan lama isticmaali karo';
    final cred = await _auth.createUserWithEmailAndPassword(email: e, password: password);
    await cred.user?.updateDisplayName(name.trim());
    await ensureProfile(name: name, phone: phone);
  }

  /// Login hal meel: email → customer/admin · Code (aan @ lahayn) → merchant
  static Future<void> signIn(String emailOrCode, String password) async {
    final v = emailOrCode.trim();
    if (!v.contains('@')) return merchantLogin(v, password);
    final e = v.toLowerCase();
    if (isMerchantEmail(e)) return merchantLogin(e.split('@').first, password);
    await _auth.signInWithEmailAndPassword(email: e, password: password);
    await ensureProfile();
  }

  /// Merchant: Code + Password → hubi ansixinta → role merchant
  static Future<void> merchantLogin(String code, String password) async {
    final c = code.trim().toUpperCase();
    final m = await _db.collection(Col.merchants).doc(c).get();
    if (!m.exists) throw 'Merchant code-kan ma jiro';
    final status = toStr(m.data()?['status']).toLowerCase();
    if (status == 'rejected') throw 'Codsigaaga waa la diiday ❌';
    if (status == 'suspended') throw 'Dukaankaaga waa la hakiyay — la xiriir LOLNYOL';
    try {
      await _auth.signInWithEmailAndPassword(email: merchantEmail(c), password: password);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') throw 'Password-ku waa khalad';
      if (e.code == 'user-not-found') throw 'Account-ka ganacsadahan lama helin — admin-ka la xiriir';
      throw e.message ?? e.code;
    }
  }

  static Future<void> resetPassword(String email) => _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());

  static Future<void> signOut() async {
    await PushService.unregister();
    await _auth.signOut();
  }

  /// 📷 Sawirka profile-ka → lolnyol_user_images/{uid}/avatar.jpg → photoUrl
  static Future<String> uploadAvatar(Uint8List bytes) async {
    final ref = FirebaseStorage.instance.ref().child(StorageDir.users).child(uid).child('avatar.jpg');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    final url = await ref.getDownloadURL();
    await userRef().set({'photoUrl': url}, SetOptions(merge: true));
    await _auth.currentUser?.updatePhotoURL(url);
    return url;
  }

  /// ✅ Play Store + App Store: user-ku wuu tirtiri karaa account-kiisa
  static Future<void> deleteAccount(String password) async {
    final u = _auth.currentUser;
    if (u == null || u.email == null) return;
    await u.reauthenticateWithCredential(EmailAuthProvider.credential(email: u.email!, password: password));
    final mail = email;
    final db = FirebaseFirestore.instance;
    try {
      for (final sub in [
        db.collection(Col.carts).doc(u.uid).collection(Col.cartItems),
        db.collection(Col.wishlists).doc(u.uid).collection(Col.wishlistItems),
      ]) {
        final docs = await sub.get();
        for (final d in docs.docs) {
          await d.reference.delete();
        }
      }
      await userRef(mail).delete();
    } catch (_) {}
    await u.delete();
  }

  static String authError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'Email-kan horay ayaa loo isticmaalay — Login samee';
        case 'invalid-email':
          return 'Email-ku sax ma aha';
        case 'weak-password':
          return 'Password-ku waa inuu ahaadaa ugu yaraan 6 xaraf';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email ama password khalad ah';
        case 'network-request-failed':
          return 'Internet ma jiro';
        case 'too-many-requests':
          return 'Isku day badan — wax yar sug';
      }
      return e.message ?? e.code;
    }
    if (e is FirebaseException && e.code == 'permission-denied') {
      return 'Firestore rules-ka ayaa diiday (permission-denied) — rules-ka LOLNYOL geli';
    }
    return e.toString();
  }
}

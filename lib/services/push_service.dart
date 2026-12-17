import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../screens/order_detail_screen.dart';
import 'auth_service.dart';

/// Background handler (app-ku xiran yahay / gadaal) — nidaamka ayaa muujiya notification-ka
@pragma('vm:entry-point')
Future<void> lolnyolBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

/// LOLNYOL PUSH — FCM token → lolnyol_users/{email}.fcmTokens
/// Server-ka (Cloud Functions · codebase "lolnyol") ayaa diraya:
///   • dalab cusub → merchant-ka dukaanka + admin-ka
///   • xaaladda dalabka → customer-ka
/// Taabo → OrderDetailScreen(orderId)
class PushService {
  PushService._();
  static final navigatorKey = GlobalKey<NavigatorState>();
  static final messengerKey = GlobalKey<ScaffoldMessengerState>();

  static final _fm = FirebaseMessaging.instance;
  static String? _registeredFor;
  static StreamSubscription<String>? _refreshSub;
  static bool _listening = false;
  static RemoteMessage? _pending;

  /// main() — hal mar
  static Future<void> init() async {
    FirebaseMessaging.onBackgroundMessage(lolnyolBackgroundHandler);
    if (_listening) return;
    _listening = true;

    // App-ku furan yahay → banner gudaha app-ka
    FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n == null) return;
      messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          backgroundColor: LC.burgundy,
          duration: const Duration(seconds: 6),
          behavior: SnackBarBehavior.floating,
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n.title ?? 'LOLNYOL', style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
            if ((n.body ?? '').isNotEmpty) Text(n.body!, style: const TextStyle(color: Colors.white70)),
          ]),
          action: (m.data['orderId'] ?? '').toString().isEmpty
              ? null
              : SnackBarAction(label: 'OPEN', textColor: LC.orange, onPressed: () => _open(m)),
        ));
    });

    // Gadaal → taabo
    FirebaseMessaging.onMessageOpenedApp.listen(_open);

    // App-ku xirnaa → taabo → furmay
    _pending = await _fm.getInitialMessage();
  }

  /// RootGate — marka la ogaado qofka (role) — hal mar uid kasta
  static Future<void> register() async {
    final mail = AuthService.email;
    if (mail.isEmpty || _registeredFor == mail) return;
    _registeredFor = mail;
    try {
      await _fm.requestPermission(alert: true, badge: true, sound: true);
      await _fm.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      final token = await _fm.getToken();
      if (token != null) await _save(token);
      await _refreshSub?.cancel();
      _refreshSub = _fm.onTokenRefresh.listen(_save);
    } catch (_) {}
    // notification-kii app-ka furay
    final p = _pending;
    if (p != null) {
      _pending = null;
      Future.delayed(const Duration(milliseconds: 600), () => _open(p));
    }
  }

  static Future<void> _save(String token) => AuthService.userRef().set({
        'fcmTokens': FieldValue.arrayUnion([token]),
        'lastTokenAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  /// Logout → device-kan ha helin notification-ka qofkan
  static Future<void> unregister() async {
    try {
      final token = await _fm.getToken();
      if (token != null && AuthService.isLoggedIn) {
        await AuthService.userRef().set({
          'fcmTokens': FieldValue.arrayRemove([token]),
        }, SetOptions(merge: true));
      }
    } catch (_) {}
    await _refreshSub?.cancel();
    _refreshSub = null;
    _registeredFor = null;
  }

  static void _open(RemoteMessage m) {
    final id = (m.data['orderId'] ?? '').toString();
    final nav = navigatorKey.currentState;
    if (id.isEmpty || nav == null) return;
    nav.push(MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: id)));
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/collections.dart';
import '../core/theme.dart';
import '../widgets/brand.dart';
import 'admin/admin_dashboard.dart';
import 'customer/home_shell.dart';
import 'merchant/merchant_dashboard.dart';
import '../services/push_service.dart';

/// Qofka galay → doorkiisa (role) ayaa go'aamiya shaashadda:
///   admin → AdminDashboard · merchant → MerchantDashboard · kale → HomeShell
/// Session-ku wuu sii jiraa ilaa Logout (Firebase Auth).
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, auth) {
        if (auth.connectionState == ConnectionState.waiting) return const SplashView();
        final u = auth.data;
        if (u == null) return const HomeShell(key: ValueKey('guest'));
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          key: ValueKey(u.uid),
          stream: FirebaseFirestore.instance.collection(Col.users).doc((u.email ?? u.uid).toLowerCase()).snapshots(),
          builder: (context, s) {
            if (!s.hasData) return const SplashView();
            final d = s.data!.data() ?? const {};
            // Admin email → had iyo jeer admin (xataa doc-ku weli ma diyaar aha)
            final role = AppConfig.isAdminEmail(u.email) ? 'admin' : (d['role'] ?? 'customer').toString();
            // 🔔 FCM token → lolnyol_users/{email}.fcmTokens (hal mar)
            if (s.data!.exists) {
              WidgetsBinding.instance.addPostFrameCallback((_) => PushService.register());
            }
            if (role == 'admin') return const AdminDashboard();
            if (role == 'merchant' && (d['merchantId'] ?? '').toString().isNotEmpty) {
              return MerchantDashboard(merchantId: d['merchantId'].toString());
            }
            return HomeShell(key: ValueKey('c_${u.uid}'));
          },
        );
      },
    );
  }
}

class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LolBrandBlock(logo: 110),
              SizedBox(height: 36),
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 2.6, color: LC.orange),
              ),
            ],
          ),
        ),
      );
}

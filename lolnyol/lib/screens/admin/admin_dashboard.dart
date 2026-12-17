import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/collections.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/auth_service.dart';
import '../../services/merchant_service.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../merchant/merchant_orders_screen.dart';
import 'admin_banners_screen.dart';
import 'admin_merchants_screen.dart';
import 'admin_withdrawals_screen.dart';
import 'register_merchant_screen.dart';

/// LOLNYOL ADMIN — maamulka suuqa oo dhan
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _Overview(onGo: (i) => setState(() => _i = i)),
      const AdminMerchantsScreen(),
      const MerchantOrdersScreen(),
      const AdminWithdrawalsScreen(),
      const AdminBannersScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _i, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        backgroundColor: Colors.white,
        indicatorColor: LC.burgundySoft,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded, color: LC.burgundy), label: 'Overview'),
          NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront_rounded, color: LC.burgundy), label: 'Merchants'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long_rounded, color: LC.burgundy), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.payments_outlined), selectedIcon: Icon(Icons.payments_rounded, color: LC.burgundy), label: 'Payouts'),
          NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign_rounded, color: LC.burgundy), label: 'Banners'),
        ],
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  final void Function(int) onGo;
  const _Overview({required this.onGo});

  Future<int> _count(String col, {String? field, Object? eq}) async {
    Query<Map<String, dynamic>> q = FirebaseFirestore.instance.collection(col);
    if (field != null) q = q.where(field, isEqualTo: eq);
    final s = await q.count().get();
    return s.count ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(mainAxisSize: MainAxisSize.min, children: [
          LolLogo(size: 30),
          SizedBox(width: 8),
          LolWordmark(size: 18),
          SizedBox(width: 6),
          Text('ADMIN', style: TextStyle(color: LC.orange, fontSize: 12, fontWeight: FontWeight.w900)),
        ]),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded, color: LC.red),
            onPressed: () async {
              if (await confirmDialog(context, title: 'Logout', yes: 'Logout')) await AuthService.signOut();
            },
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: MerchantService.all(),
        builder: (context, ms) {
          final merchants = ms.data ?? const [];
          final sales = merchants.fold<double>(0, (s, m) => s + toNum(m['totalSales']));
          final commission = merchants.fold<double>(0, (s, m) => s + toNum(m['commissionEarned']));
          final wallets = merchants.fold<double>(0, (s, m) => s + toNum(m['wallet']));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(gradient: LC.burgundyGrad, borderRadius: BorderRadius.circular(22)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('LOLNYOL Revenue (commission)', style: TextStyle(color: Colors.white70)),
                  Text(money(commission), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text('GMV ${money(sales)}  •  Merchant wallets ${money(wallets)}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                ]),
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.6,
                children: [
                  _stat(context, Icons.storefront_rounded, 'Merchants', Future.value(merchants.length), LC.burgundy, () => onGo(1)),
                  _stat(context, Icons.people_alt_rounded, 'Customers', _count(Col.users, field: 'role', eq: 'customer'), LC.blue, null),
                  _stat(context, Icons.inventory_2_rounded, 'Products', _count(Col.products), LC.orange, null),
                  _stat(context, Icons.receipt_long_rounded, 'Pending orders', _count(Col.orders, field: 'status', eq: 'pending'),
                      LC.amber, () => onGo(2)),
                  _stat(context, Icons.payments_rounded, 'Payout requests',
                      _count(Col.withdrawals, field: 'status', eq: 'pending'), LC.green, () => onGo(3)),
                  _stat(context, Icons.hourglass_top_rounded, 'Merchants pending',
                      Future.value(merchants.where((m) => m['status'] == 'pending').length), LC.red, () => onGo(1)),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: LC.orange),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterMerchantScreen())),
                icon: const Icon(Icons.add_business_rounded),
                label: const Text('Register New Merchant'),
              ),
              const SectionHeader('Top merchants'),
              ...(List<Map<String, dynamic>>.from(merchants)
                    ..sort((a, b) => toNum(b['totalSales']).compareTo(toNum(a['totalSales']))))
                  .take(5)
                  .map((m) => ListTile(
                        tileColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        leading: ClipOval(child: NetImg(toStr(m['image']), width: 40, height: 40, placeholder: Icons.storefront_rounded)),
                        title: Text(toStr(m['name']), style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('${m['id']} • ${toStr(m['category'])}'),
                        trailing: Text(money(toNum(m['totalSales'])), style: const TextStyle(fontWeight: FontWeight.w900)),
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => AdminMerchantDetail(merchantId: m['id']))),
                      )),
            ],
          );
        },
      ),
    );
  }

  Widget _stat(BuildContext context, IconData i, String l, Future<int> v, Color c, VoidCallback? onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: LC.line)),
          child: Row(children: [
            CircleAvatar(backgroundColor: c.withValues(alpha: 0.12), child: Icon(i, color: c)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                FutureBuilder<int>(
                  future: v,
                  builder: (_, s) => Text(s.hasData ? '${s.data}' : '…',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                ),
                Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: LC.muted, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      );
}

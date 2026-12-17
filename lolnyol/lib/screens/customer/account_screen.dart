import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/collections.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/order.dart';
import '../../services/auth_service.dart';
import '../../services/merchant_service.dart';
import '../../services/order_service.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart';
import '../auth/merchant_login_screen.dart';
import '../auth/register_screen.dart';
import 'orders_screen.dart';
import 'wishlist_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AuthService.isLoggedIn) return const _GuestAccount();
    return Scaffold(
      body: StreamBuilder<Map<String, dynamic>>(
        stream: AuthService.userStream(),
        builder: (context, s) {
          final u = s.data ?? const {};
          final name = toStr(u['name']).isEmpty ? 'User' : toStr(u['name']);
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              Stack(
                children: [
                  Container(
                    height: 230,
                    color: LC.burgundy,
                    padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 12, 0),
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            icon: const Icon(Icons.settings_outlined, color: Colors.white),
                            onPressed: () => _push(context, const ProfileSettingsScreen()),
                          ),
                        ),
                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 38,
                              backgroundColor: Colors.white,
                              child: Icon(Icons.person_rounded, size: 52, color: Color(0xFFBDBDBD)),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Welcome,', style: TextStyle(color: Colors.white70)),
                                  Text(name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                                  Text(toStr(u['email']), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 196),
                    child: _OrdersCard(onTap: (t) => _push(context, OrdersScreen(initial: t))),
                  ),
                ],
              ),
              WhiteCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    MenuTile(Icons.receipt_long_outlined, 'My Orders', () => _push(context, const OrdersScreen())),
                    const Divider(indent: 16, endIndent: 16),
                    MenuTile(Icons.favorite_border_rounded, 'Wishlist', () => _push(context, const WishlistScreen())),
                    const Divider(indent: 16, endIndent: 16),
                    MenuTile(Icons.location_on_outlined, 'Addresses', () => _push(context, const AddressScreen())),
                    const Divider(indent: 16, endIndent: 16),
                    MenuTile(Icons.credit_card_rounded, 'Payment Methods', () => _push(context, const PaymentMethodsScreen())),
                    const Divider(indent: 16, endIndent: 16),
                    _NotifTile(onTap: () => _push(context, const NotificationsScreen())),
                    const Divider(indent: 16, endIndent: 16),
                    MenuTile(Icons.help_outline_rounded, 'Help & Support', () => _push(context, const HelpScreen())),
                    const Divider(indent: 16, endIndent: 16),
                    MenuTile(Icons.settings_outlined, 'Settings', () => _push(context, const ProfileSettingsScreen())),
                  ],
                ),
              ),
              WhiteCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  MenuTile(Icons.storefront_rounded, 'Sell on LOLNYOL', () => _push(context, const HelpScreen(seller: true)),
                      color: LC.orange),
                  const Divider(indent: 16, endIndent: 16),
                  MenuTile(Icons.logout_rounded, 'Logout', () async {
                    if (await confirmDialog(context, title: 'Logout', body: 'Ma hubtaa inaad ka baxayso?', yes: 'Logout')) {
                      await AuthService.signOut();
                    }
                  }, color: LC.red, trailing: const SizedBox.shrink()),
                ]),
              ),
              const SizedBox(height: 24),
              const Center(child: LolTagline(size: 10, color: LC.muted)),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  static void _push(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));
}

class _OrdersCard extends StatelessWidget {
  final void Function(String tab) onTap;
  const _OrdersCard({required this.onTap});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<LolOrder>>(
        stream: OrderService.mine(),
        builder: (context, s) {
          final l = s.data ?? const <LolOrder>[];
          int c(bool Function(LolOrder) f) => l.where(f).length;
          Widget item(IconData i, String label, String tab, int n) => Expanded(
                child: InkWell(
                  onTap: () => onTap(tab),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(children: [
                      Badge(
                        isLabelVisible: n > 0,
                        backgroundColor: LC.orange,
                        label: Text('$n'),
                        child: Icon(i, size: 28),
                      ),
                      const SizedBox(height: 6),
                      Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
              );
          return WhiteCard(
            child: Column(
              children: [
                Row(children: [
                  const Expanded(child: Text('My Orders', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
                  GestureDetector(
                    onTap: () => onTap('all'),
                    child: const Row(children: [
                      Text('View All', style: TextStyle(fontWeight: FontWeight.w600)),
                      Icon(Icons.chevron_right_rounded, size: 20),
                    ]),
                  ),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  item(Icons.inventory_2_outlined, 'Pending', 'pending',
                      c((o) => o.status == 'pending' || o.status == 'approved')),
                  item(Icons.local_shipping_outlined, 'Shipped', 'shipped', c((o) => o.status == 'shipped')),
                  item(Icons.markunread_mailbox_outlined, 'Delivered', 'delivered', 0),
                  item(Icons.cancel_outlined, 'Cancelled', 'cancelled', 0),
                ]),
              ],
            ),
          );
        },
      );
}

class _NotifTile extends StatelessWidget {
  final VoidCallback onTap;
  const _NotifTile({required this.onTap});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Map<String, dynamic>>>(
        stream: MerchantService.notifications(userId: AuthService.uid),
        builder: (context, s) {
          final n = (s.data ?? const []).where((e) => e['read'] != true).length;
          return MenuTile(
            Icons.notifications_none_rounded,
            'Notifications',
            onTap,
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (n > 0) Badge(backgroundColor: LC.orange, label: Text('$n')),
              const Icon(Icons.chevron_right_rounded, color: LC.muted),
            ]),
          );
        },
      );
}

class _GuestAccount extends StatelessWidget {
  const _GuestAccount();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 30),
              const Center(child: LolBrandBlock(logo: 100)),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                child: const Text('Login'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                child: const Text('Create account'),
              ),
              const SizedBox(height: 30),
              const Divider(),
              MenuTile(Icons.storefront_rounded, 'Seller Center — Merchant Login',
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MerchantLoginScreen())),
                  color: LC.burgundy),
              MenuTile(Icons.help_outline_rounded, 'Help & Support',
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpScreen()))),
            ],
          ),
        ),
      );
}

// ═════════════════ Sub-screens ═════════════════

class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});
  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  final _addr = TextEditingController();
  final _city = TextEditingController();
  final _phone = TextEditingController();

  @override
  void initState() {
    super.initState();
    AuthService.userRef().get().then((s) {
      final d = s.data() ?? {};
      _addr.text = toStr(d['address']);
      _city.text = toStr(d['city']);
      _phone.text = toStr(d['phone']);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Addresses')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _city, decoration: const InputDecoration(labelText: 'City (e.g. Mogadishu)')),
          const SizedBox(height: 12),
          TextField(controller: _addr, maxLines: 2, decoration: const InputDecoration(labelText: 'Address (degmo, xaafad)')),
          const SizedBox(height: 12),
          TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone')),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () async {
              await AuthService.userRef().set(
                  {'address': _addr.text.trim(), 'city': _city.text.trim(), 'phone': _phone.text.trim()},
                  SetOptions(merge: true));
              if (context.mounted) {
                snack(context, 'Waa la kaydiyay ✅', ok: true);
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ]),
      );
}

class PaymentMethodsScreen extends StatelessWidget {
  const PaymentMethodsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Payment Methods')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(gradient: LC.burgundyGrad, borderRadius: BorderRadius.circular(20)),
              child: const Row(children: [
                Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 36),
                SizedBox(width: 12),
                Expanded(
                  child: Text('LOLNYOL Digital Payments\nMobile money & cash on delivery',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            for (final m in AppConfig.paymentMethods)
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: LC.line)),
                child: ListTile(
                  leading: Icon(m == 'Cash on Delivery' ? Icons.payments_outlined : Icons.phone_android_rounded,
                      color: LC.burgundy),
                  title: Text(m, style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: const Icon(Icons.check_circle_rounded, color: LC.green),
                ),
              ),
          ],
        ),
      );
}

class NotificationsScreen extends StatelessWidget {
  final String? merchantId;
  const NotificationsScreen({super.key, this.merchantId});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: StreamBuilder<List<Map<String, dynamic>>>(
          stream: merchantId != null
              ? MerchantService.notifications(merchantId: merchantId)
              : MerchantService.notifications(userId: AuthService.uid),
          builder: (context, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
            final l = s.data!;
            MerchantService.markRead(l);
            if (l.isEmpty) return const EmptyState(icon: Icons.notifications_none_rounded, title: 'Ogeysiis ma jiro');
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: l.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final n = l[i];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: n['read'] == true ? Colors.white : LC.orangeSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: LC.line),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const CircleAvatar(
                      backgroundColor: LC.burgundySoft,
                      child: Icon(Icons.notifications_rounded, color: LC.burgundy),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(toStr(n['title']), style: const TextStyle(fontWeight: FontWeight.w900)),
                        Text(toStr(n['body'])),
                        const SizedBox(height: 4),
                        Text(timeAgo(toDate(n['createdAt'])), style: const TextStyle(color: LC.muted, fontSize: 12)),
                      ]),
                    ),
                  ]),
                );
              },
            );
          },
        ),
      );
}

class HelpScreen extends StatelessWidget {
  final bool seller;
  const HelpScreen({super.key, this.seller = false});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(seller ? 'Sell on LOLNYOL' : 'Help & Support')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Center(child: LolBrandBlock(logo: 80)),
            const SizedBox(height: 24),
            if (seller)
              const WhiteCard(
                margin: EdgeInsets.zero,
                child: Text(
                  'Ma rabtaa inaad alaabtaada ku iibiso LOLNYOL?\n\n'
                  '1. La xiriir LOLNYOL Admin (telefoon / email hoose)\n'
                  '2. Admin-ka ayaa dukaankaaga diiwaangelinaya\n'
                  '3. Waxaad helaysaa Merchant Code + Password\n'
                  '4. Gal Seller Center → soo dhig alaabtaada 🚀',
                  style: TextStyle(height: 1.6),
                ),
              ),
            const SizedBox(height: 12),
            WhiteCard(
              margin: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              child: Column(children: [
                MenuTile(Icons.phone_rounded, AppConfig.supportPhone, () {}, trailing: const SizedBox.shrink()),
                const Divider(indent: 16, endIndent: 16),
                MenuTile(Icons.mail_outline_rounded, AppConfig.supportEmail, () {}, trailing: const SizedBox.shrink()),
                const Divider(indent: 16, endIndent: 16),
                MenuTile(Icons.support_agent_rounded, '24/7 Support — Always here', () {},
                    trailing: const SizedBox.shrink()),
              ]),
            ),
            const SizedBox(height: 20),
            const Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _Trust(Icons.verified_user_outlined, 'SAFE & SECURE', 'Shopping'),
              _Trust(Icons.workspace_premium_outlined, 'BEST QUALITY', 'Products'),
              _Trust(Icons.local_shipping_outlined, 'FAST DELIVERY', 'Worldwide'),
              _Trust(Icons.headset_mic_outlined, '24/7 SUPPORT', 'Always Here'),
            ]),
          ],
        ),
      );
}

class _Trust extends StatelessWidget {
  final IconData i;
  final String a, b;
  const _Trust(this.i, this.a, this.b);
  @override
  Widget build(BuildContext context) => Column(children: [
        Icon(i, color: LC.burgundy, size: 30),
        const SizedBox(height: 6),
        Text(a, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900)),
        Text(b, style: const TextStyle(fontSize: 9.5, color: LC.muted)),
      ]);
}

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});
  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void initState() {
    super.initState();
    AuthService.userRef().get().then((s) {
      _name.text = toStr(s.data()?['name']);
      _phone.text = toStr(s.data()?['phone']);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name')),
          const SizedBox(height: 12),
          TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone')),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () async {
              await AuthService.userRef().set({'name': _name.text.trim(), 'phone': _phone.text.trim()}, SetOptions(merge: true));
              await AuthService.user?.updateDisplayName(_name.text.trim());
              if (context.mounted) {
                snack(context, 'Profile updated ✅', ok: true);
                Navigator.pop(context);
              }
            },
            child: const Text('Save changes'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () async {
              final e = AuthService.user?.email;
              if (e == null) return;
              await AuthService.resetPassword(e);
              if (context.mounted) snack(context, 'Link-ga password-ka email-kaaga ayaa loo diray', ok: true);
            },
            child: const Text('Change password'),
          ),
        ]),
      );
}

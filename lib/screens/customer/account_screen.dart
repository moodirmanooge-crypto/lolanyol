import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/collections.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/order.dart';
import '../../services/auth_service.dart';
import '../../services/merchant_service.dart';
import '../../services/order_service.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/legal.dart';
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
      backgroundColor: const Color(0xFFFCFCFD),
      body: StreamBuilder<Map<String, dynamic>>(
        stream: AuthService.userStream(),
        builder: (context, s) {
          final u = s.data ?? const {};
          return ListView(
            padding: EdgeInsets.zero,
            physics: const BouncingScrollPhysics(),
            children: [
              _Header(u: u),
              Transform.translate(offset: const Offset(0, -26), child: const FadeSlideIn(index: 1, child: _OrdersCard())),
              FadeSlideIn(
                index: 2,
                child: _MenuCard(items: [
                  _Item(Icons.receipt_long_outlined, 'My Orders', 'Track and manage your orders',
                      () => _push(context, const OrdersScreen())),
                  _Item(Icons.favorite_border_rounded, 'Wishlist', 'Your saved products',
                      () => _push(context, const WishlistScreen())),
                  _Item(Icons.location_on_outlined, 'Addresses', 'Manage your delivery addresses',
                      () => _push(context, const AddressScreen())),
                  _Item(Icons.credit_card_rounded, 'Payment Methods', 'Cash, EVC Plus, and more',
                      () => _push(context, const PaymentMethodsScreen())),
                  _Item(Icons.notifications_none_rounded, 'Notifications', 'Stay updated with your orders & deals',
                      () => _push(context, const NotificationsScreen()),
                      dot: true),
                  _Item(Icons.headset_mic_outlined, 'Help & Support', 'Get help, FAQs, and contact us',
                      () => _push(context, const HelpScreen())),
                  _Item(Icons.description_outlined, 'Terms of Service', 'Rules for using LOLNYOL',
                      () => openTerms(context)),
                  _Item(Icons.privacy_tip_outlined, 'Privacy Policy', 'How we protect your data',
                      () => openPrivacy(context)),
                ]),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(index: 3, child: _VipCard(points: toNum(u['points']).toInt())),
              const SizedBox(height: 14),
              FadeSlideIn(
                index: 4,
                child: _MenuCard(items: [
                  _Item(Icons.storefront_rounded, 'Sell on LOLNYOL', 'Become a LOLNYOL merchant',
                      () => _push(context, const HelpScreen(seller: true)),
                      color: LC.orange),
                  _Item(Icons.logout_rounded, 'Logout', 'Sign out of this device', () async {
                    if (await confirmDialog(context, title: 'Logout', body: 'Ma hubtaa inaad ka baxayso?', yes: 'Logout')) {
                      await AuthService.signOut();
                    }
                  }, color: LC.red),
                  _Item(Icons.person_remove_outlined, 'Delete account', 'Permanently delete your account',
                      () => _deleteAccount(context),
                      color: LC.muted),
                ]),
              ),
              const SizedBox(height: 18),
              const Center(child: LolTagline(size: 10, color: LC.muted)),
              const SizedBox(height: 120),
            ],
          );
        },
      ),
    );
  }

  static void _push(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

  static Future<void> _deleteAccount(BuildContext context) async {
    final pass = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete account?', style: TextStyle(fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Account-kaaga, cart-ka iyo wishlist-ka si joogto ah ayaa loo tirtirayaa. '
              'Geli password-kaaga si aad u xaqiijiso.'),
          const SizedBox(height: 12),
          TextField(controller: pass, obscureText: true, decoration: const InputDecoration(hintText: 'Password')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: LC.red, minimumSize: const Size(90, 42)),
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await AuthService.deleteAccount(pass.text);
      if (context.mounted) snack(context, 'Account-kaaga waa la tirtiray', ok: true);
    } catch (e) {
      if (context.mounted) snack(context, AuthService.authError(e));
    }
  }
}

/// Privacy Policy — browser
Future<void> openPrivacyPolicy(BuildContext context) async {
  final ok = await launchUrl(Uri.parse(AppConfig.privacyUrl), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) snack(context, AppConfig.privacyUrl);
}

// ── Header: sawir · magac · points ──
class _Header extends StatefulWidget {
  final Map<String, dynamic> u;
  const _Header({required this.u});

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  bool _uploading = false;

  Future<void> _pickPhoto() async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 10),
          const Text('Profile photo', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded, color: LC.burgundy),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(c, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_rounded, color: LC.orange),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(c, ImageSource.camera),
          ),
        ]),
      ),
    );
    if (src == null) return;
    final x = await ImagePicker().pickImage(source: src, imageQuality: 80, maxWidth: 700);
    if (x == null) return;
    setState(() => _uploading = true);
    try {
      await AuthService.uploadAvatar(await x.readAsBytes());
      if (mounted) snack(context, 'Sawirka waa la beddelay ✅', ok: true);
    } catch (e) {
      if (mounted) snack(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.u;
    final name = toStr(u['name']).isEmpty ? 'User' : toStr(u['name']);
    final photo = toStr(u['photoUrl']);
    final points = toNum(u['points']).toInt();
    final vouchers = toNum(u['vouchers']).toInt();
    final vip = points >= 1000;
    return Container(
      padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 6, 12, 50),
      decoration: const BoxDecoration(
        gradient: LC.burgundyGrad,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Stack(children: [
        Positioned(
          right: 4,
          bottom: 0,
          child: Floating(
            dy: 6,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
              child: Image.asset('assets/images/bag.png', height: 64, errorBuilder: (_, __, ___) => const SizedBox()),
            ),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: LolHeaderLogoWhite()),
            IconButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileSettingsScreen())),
              icon: const Icon(Icons.settings_outlined, color: Colors.white),
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            GestureDetector(
              onTap: _uploading ? null : _pickPhoto,
              child: Stack(children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: ClipOval(
                    child: SizedBox(
                      width: 84,
                      height: 84,
                      child: _uploading
                          ? const Center(child: CircularProgressIndicator(color: LC.burgundy))
                          : (photo.isEmpty
                              ? Container(
                                  color: const Color(0xFFEFEFF2),
                                  child: const Icon(Icons.person_rounded, size: 60, color: Color(0xFFBDBDC4)),
                                )
                              : Hero(tag: 'avatar', child: NetImg(photo, width: 84, height: 84))),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Pulse(
                    min: 0.95,
                    max: 1.08,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: LC.orange,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.photo_camera_rounded, size: 15, color: Colors.white),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Welcome,', style: TextStyle(color: Colors.white70, fontSize: 14)),
                Row(children: [
                  Flexible(
                    child: Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                  ),
                  if (vip) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFFFFC83D), borderRadius: BorderRadius.circular(10)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.workspace_premium_rounded, size: 13, color: LC.burgundy),
                        Text(' VIP', style: TextStyle(color: LC.burgundy, fontWeight: FontWeight.w900, fontSize: 11)),
                      ]),
                    ),
                  ],
                ]),
                Text(toStr(u['email']).isEmpty ? AuthService.email : toStr(u['email']),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ]),
            ),
            const SizedBox(width: 70),
          ]),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            margin: const EdgeInsets.only(right: 90),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white38),
              color: Colors.white.withValues(alpha: 0.06),
            ),
            child: Row(children: [
              const Icon(Icons.monetization_on_rounded, color: Color(0xFFFFC83D), size: 22),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  child: Text('$points Points',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                ),
              ),
              Container(width: 1, height: 20, color: Colors.white38, margin: const EdgeInsets.symmetric(horizontal: 12)),
              const Icon(Icons.confirmation_number_rounded, color: Color(0xFFFFC83D), size: 22),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  child: Text('$vouchers Vouchers',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                ),
              ),
            ]),
          ),
        ]),
      ]),
    );
  }
}

/// LOLNYOL (cadaan) — header-ka burgundy
class LolHeaderLogoWhite extends StatelessWidget {
  const LolHeaderLogoWhite({super.key});

  @override
  Widget build(BuildContext context) => const Row(mainAxisSize: MainAxisSize.min, children: [
        LolWordmark(size: 22, color: Colors.white),
      ]);
}

class _OrdersCard extends StatelessWidget {
  const _OrdersCard();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<LolOrder>>(
        stream: OrderService.mine(),
        builder: (context, s) {
          final l = s.data ?? const <LolOrder>[];
          int c(bool Function(LolOrder) f) => l.where(f).length;
          Widget tile(int i, IconData icon, String label, String tab, int n, Color color, Color bg) => Expanded(
                child: Pressable(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrdersScreen(initial: tab))),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
                    child: Column(children: [
                      Badge(
                        isLabelVisible: i == 0 && n > 0,
                        backgroundColor: LC.red,
                        label: Text('$n'),
                        child: Icon(icon, size: 30, color: color),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
                      Text('$n Order${n == 1 ? '' : 's'}', style: const TextStyle(color: LC.muted, fontSize: 11.5)),
                    ]),
                  ),
                ),
              );
          return WhiteCard(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
            child: Column(children: [
              Row(children: [
                const Icon(Icons.inventory_2_outlined, color: LC.burgundy, size: 26),
                const SizedBox(width: 8),
                const Expanded(child: Text('My Orders', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18))),
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersScreen())),
                  child: const Row(children: [
                    Text('View All', style: TextStyle(fontWeight: FontWeight.w800, color: LC.burgundy)),
                    Icon(Icons.arrow_forward_rounded, size: 18, color: LC.burgundy),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                tile(0, Icons.inventory_2_outlined, 'Pending', 'pending',
                    c((o) => o.status == 'pending' || o.status == 'approved'), LC.burgundy, LC.burgundySoft),
                tile(1, Icons.local_shipping_outlined, 'Shipped', 'shipped', c((o) => o.status == 'shipped'), LC.orange,
                    LC.orangeSoft),
                tile(2, Icons.check_box_outlined, 'Delivered', 'delivered', c((o) => o.status == 'delivered'), LC.green,
                    const Color(0xFFE8F6EE)),
                tile(3, Icons.cancel_outlined, 'Cancelled', 'cancelled', c((o) => o.status == 'cancelled'), LC.red,
                    const Color(0xFFFDECEC)),
              ]),
            ]),
          );
        },
      );
}

class _Item {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final Color color;
  final bool dot;
  _Item(this.icon, this.title, this.subtitle, this.onTap, {this.color = LC.burgundy, this.dot = false});
}

class _MenuCard extends StatelessWidget {
  final List<_Item> items;
  const _MenuCard({required this.items});

  @override
  Widget build(BuildContext context) => WhiteCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(indent: 76, endIndent: 16),
            InkWell(
              onTap: items[i].onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(children: [
                  Stack(clipBehavior: Clip.none, children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: items[i].color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(items[i].icon, color: items[i].color),
                    ),
                    if (items[i].dot)
                      StreamBuilder<List<Map<String, dynamic>>>(
                        stream: MerchantService.notifications(userId: AuthService.uid),
                        builder: (context, s) {
                          final n = (s.data ?? const []).where((e) => e['read'] != true).length;
                          if (n == 0) return const SizedBox.shrink();
                          return Positioned(
                            right: -3,
                            top: -3,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: LC.orange,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          );
                        },
                      ),
                  ]),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(items[i].title,
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              color: items[i].color == LC.burgundy ? LC.black : items[i].color)),
                      Text(items[i].subtitle, style: const TextStyle(color: LC.muted, fontSize: 12.5)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: LC.muted),
                ]),
              ),
            ),
          ],
        ]),
      );
}

class _VipCard extends StatelessWidget {
  final int points;
  const _VipCard({required this.points});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(gradient: LC.burgundyGrad, borderRadius: BorderRadius.circular(22)),
        child: Row(children: [
          const Pulse(child: Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFC83D), size: 40)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'LOLNYOL ', style: TextStyle(color: Colors.white)),
                  TextSpan(text: 'VIP', style: TextStyle(color: Color(0xFFFFC83D))),
                ]),
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
              ),
              const SizedBox(height: 2),
              Text(
                points >= 1000
                    ? 'You are a VIP member — enjoy exclusive deals!'
                    : 'Collect ${1000 - points} more points to unlock exclusive deals.',
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: (points / 1000).clamp(0.02, 1.0).toDouble()),
                  duration: const Duration(milliseconds: 1200),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => LinearProgressIndicator(
                    value: v,
                    minHeight: 6,
                    backgroundColor: Colors.white24,
                    color: LC.orange,
                  ),
                ),
              ),
            ]),
          ),
        ]),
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
              const SizedBox(height: 20),
              const LegalFooter(showSupport: false),
              const SizedBox(height: 110),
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
  Widget build(BuildContext context) => SupportScreen(seller: seller);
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

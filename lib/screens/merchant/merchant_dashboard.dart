import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/categories.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/order.dart';
import '../../services/auth_service.dart';
import '../../services/merchant_service.dart';
import '../../services/order_service.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../customer/account_screen.dart' show NotificationsScreen;
import '../customer/store_screen.dart';
import 'add_product_screen.dart';
import 'merchant_orders_screen.dart';
import 'merchant_products_screen.dart';
import 'merchant_subcategories_screen.dart';
import 'store_profile_screen.dart';
import 'withdraw_screen.dart';

/// LOLNYOL SELLER CENTER — dashboard-ka ganacsadaha
/// [asAdmin] = admin-ka ayaa maamulaya dukaankan (Logout → dib u noqo)
class MerchantDashboard extends StatefulWidget {
  final String merchantId;
  final bool asAdmin;
  const MerchantDashboard({super.key, required this.merchantId, this.asAdmin = false});

  @override
  State<MerchantDashboard> createState() => _MerchantDashboardState();
}

class _MerchantDashboardState extends State<MerchantDashboard> {
  late final Stream<Map<String, dynamic>> _m = MerchantService.stream(widget.merchantId);
  late final Stream<List<LolOrder>> _orders = OrderService.forMerchant(widget.merchantId);
  StreamSubscription<List<LolOrder>>? _sub;
  Set<String>? _seen;
  bool _hide = false;
  int _period = 30;

  String get mid => widget.merchantId;

  @override
  void initState() {
    super.initState();
    // 🛒 Dalab cusub → ogeysiis app-ka dhexdiisa
    _sub = _orders.listen((l) {
      final ids = l.map((o) => o.id).toSet();
      if (_seen != null) {
        final fresh = l.where((o) => !_seen!.contains(o.id) && o.status == 'pending').toList();
        if (fresh.isNotEmpty && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            backgroundColor: LC.burgundy,
            duration: const Duration(seconds: 6),
            content: Text('🛒 New order — ${fresh.first.customerName} • ${money(fresh.first.total)}'),
            action: SnackBarAction(label: 'OPEN', textColor: LC.orange, onPressed: _openOrders),
          ));
        }
      }
      _seen = ids;
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
  void _openOrders() => _push(MerchantOrdersScreen(merchantId: mid));

  Future<void> _toggleStore(bool closed) async {
    if (closed) {
      await MerchantService.setClosed(mid, false);
      await MerchantService.update(mid, {'openingTime': ''});
      return;
    }
    TimeOfDay? t;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Close your store', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            const Text('Customer-ku wuu arkayaa in dukaanku xiran yahay.', style: TextStyle(color: LC.muted)),
            const SizedBox(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: LC.line)),
              leading: const Icon(Icons.access_time_rounded, color: LC.orange),
              title: Text(t == null ? 'Opening time (optional)' : 'Opens at ${t!.format(c)}'),
              onTap: () async {
                final p = await showTimePicker(context: c, initialTime: TimeOfDay.now());
                if (p != null) set(() => t = p);
              },
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel'))),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: LC.red),
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Close store'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await MerchantService.setClosed(mid, true);
    await MerchantService.update(mid, {'openingTime': t == null ? '' : t!.format(context)});
  }

  Future<void> _logout() async {
    if (widget.asAdmin) return Navigator.pop(context);
    if (await confirmDialog(context, title: 'Logout', body: 'Ma hubtaa inaad ka baxayso?', yes: 'Logout')) {
      await AuthService.signOut();
    }
  }

  Future<void> _changeLogo() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 900);
    if (x == null) return;
    final url = await MerchantService.uploadImage(mid, await x.readAsBytes());
    await MerchantService.update(mid, {'image': url});
    if (mounted) snack(context, 'Logo updated ✅', ok: true);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>>(
      stream: _m,
      builder: (context, ms) {
        if (!ms.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: LC.burgundy)));
        }
        final m = ms.data!;
        if (m['_exists'] != true) return _gate('Dukaankan lama helin', 'Code: $mid', Icons.error_outline_rounded);
        final status = toStr(m['status']).toLowerCase();
        if (!widget.asAdmin && (status == 'pending' || status == 'rejected' || status == 'suspended')) {
          return _gate(
            status == 'pending' ? 'Sugaya ansixinta admin-ka' : (status == 'rejected' ? 'Codsigaaga waa la diiday' : 'Dukaanka waa la hakiyay'),
            status == 'pending' ? 'Marka LOLNYOL Admin ansixiyo ayaad geli kartaa.' : toStr(m['rejectReason']),
            status == 'pending' ? Icons.hourglass_top_rounded : Icons.block_rounded,
          );
        }
        return Scaffold(
          body: StreamBuilder<List<LolOrder>>(
            stream: _orders,
            builder: (context, os) {
              final orders = os.data ?? const <LolOrder>[];
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Stack(children: [
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        bottom: 70,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LC.burgundyGrad,
                            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                          ),
                        ),
                      ),
                      Column(children: [_header(m), FadeSlideIn(from: const Offset(0, 0.25), child: _wallet(m))]),
                    ]),
                  ),
                  const SliverToBoxAdapter(child: SectionHeader('Quick Actions')),
                  SliverToBoxAdapter(child: _actions(m, orders)),
                  SliverToBoxAdapter(child: _overview(m, orders)),
                  SliverToBoxAdapter(child: SectionHeader('Recent Orders', onViewAll: _openOrders)),
                  SliverToBoxAdapter(child: _recent(orders)),
                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _gate(String title, String body, IconData icon) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const LolLogo(size: 80),
                const SizedBox(height: 18),
                Icon(icon, size: 44, color: LC.orange),
                const SizedBox(height: 10),
                Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(body, textAlign: TextAlign.center, style: const TextStyle(color: LC.muted)),
                const SizedBox(height: 22),
                TextButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout_rounded, color: LC.red),
                  label: const Text('Logout', style: TextStyle(color: LC.red, fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _header(Map<String, dynamic> m) {
    final closed = m['isClosed'] == true;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 8, 8, 18),
      child: Column(
        children: [
          Row(children: [
            if (widget.asAdmin)
              IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
            const LolWordmark(size: 20, color: Colors.white),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: LC.orange, borderRadius: BorderRadius.circular(6)),
              child: Text(widget.asAdmin ? 'ADMIN' : 'SELLER',
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
            ),
            const Spacer(),
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: MerchantService.notifications(merchantId: mid),
              builder: (context, s) {
                final n = (s.data ?? const []).where((e) => e['read'] != true).length;
                return IconButton(
                  onPressed: () => _push(NotificationsScreen(merchantId: mid)),
                  icon: Badge(
                    isLabelVisible: n > 0,
                    backgroundColor: LC.orange,
                    label: Text('$n'),
                    child: const Icon(Icons.notifications_none_rounded, color: Colors.white),
                  ),
                );
              },
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
              color: Colors.white,
              onSelected: (v) {
                if (v == 'view') _push(StoreScreen(merchantId: mid));
                if (v == 'profile') _push(StoreProfileScreen(merchantId: mid));
                if (v == 'logout') _logout();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'view', child: Text('View my store')),
                const PopupMenuItem(value: 'profile', child: Text('Store profile')),
                PopupMenuItem(value: 'logout', child: Text(widget.asAdmin ? 'Back to Admin' : 'Logout')),
              ],
            ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            GestureDetector(
              onTap: _changeLogo,
              child: Stack(children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: ClipOval(child: NetImg(toStr(m['image']), width: 66, height: 66, placeholder: Icons.storefront_rounded)),
                ),
                const Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(radius: 11, backgroundColor: LC.orange, child: Icon(Icons.camera_alt_rounded, size: 12, color: Colors.white)),
                ),
              ]),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(toStr(m['name']),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                Text('${categoryById(toStr(m['category'])).name} • Code: $mid',
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                const SizedBox(height: 4),
                Row(children: [
                  Icon(Icons.circle, size: 10, color: closed ? const Color(0xFFFF8A80) : const Color(0xFF69F0AE)),
                  const SizedBox(width: 5),
                  Text(closed ? 'Closed${toStr(m['openingTime']).isEmpty ? '' : ' • opens ${m['openingTime']}'}' : 'Open',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ]),
              ]),
            ),
            GestureDetector(
              onTap: () => _toggleStore(closed),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: closed ? LC.green : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Text(closed ? 'Open now' : 'Close',
                    style: TextStyle(color: closed ? Colors.white : LC.red, fontWeight: FontWeight.w900)),
              ),
            ),
            const SizedBox(width: 8),
          ]),
        ],
      ),
    );
  }

  Widget _wallet(Map<String, dynamic> m) {
    final wallet = toNum(m['wallet']);
    final commission = toNum(m['commission'] ?? 10);
    return Transform.translate(
      offset: Offset.zero,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: LC.black,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 8))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.account_balance_wallet_rounded, color: LC.orange),
            const SizedBox(width: 8),
            const Text('Net Wallet Balance', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
            const Spacer(),
            GestureDetector(
              onTap: () => setState(() => _hide = !_hide),
              child: Icon(_hide ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: Colors.white54, size: 20),
            ),
          ]),
          const SizedBox(height: 8),
          Text(_hide ? '••••' : money(wallet),
              style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)),
          Text(
              'Total sales ${_hide ? '••••' : money(toNum(m['totalSales']))}  •  Withdrawn ${_hide ? '••••' : money(toNum(m['totalWithdrawn']))}  •  Commission ${commission.toStringAsFixed(0)}%',
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: LC.orange, minimumSize: const Size(160, 46)),
              onPressed: () => _push(WithdrawScreen(merchantId: mid, merchantName: toStr(m['name']))),
              icon: const Icon(Icons.arrow_outward_rounded),
              label: const Text('Withdraw'),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _actions(Map<String, dynamic> m, List<LolOrder> orders) {
    final pending = orders.where((o) => o.status == 'pending').length;
    final items = <(IconData, String, String, VoidCallback, int)>[
      (Icons.add_box_rounded, 'Add Product', 'Soo dhig alaab', () => _push(AddProductScreen(merchantId: mid)), 0),
      (Icons.inventory_2_rounded, 'My Products', 'Maamul alaabta', () => _push(MerchantProductsScreen(merchantId: mid)), 0),
      (Icons.receipt_long_rounded, 'Orders', 'Dalabyada', _openOrders, pending),
      (Icons.category_rounded, 'Subcategories', 'Qaybahaaga', () => _push(MerchantSubcategoriesScreen(merchantId: mid)), 0),
      (Icons.payments_rounded, 'Withdraw', 'Lacag bixin', () => _push(WithdrawScreen(merchantId: mid, merchantName: toStr(m['name']))), 0),
      (Icons.storefront_rounded, 'Store Profile', 'Xogta dukaanka', () => _push(StoreProfileScreen(merchantId: mid)), 0),
    ];
    return Transform.translate(
      offset: Offset.zero,
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        crossAxisCount: MediaQuery.of(context).size.width > 700 ? 6 : 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.95,
        children: items
            .asMap()
            .entries
            .map((e) => (e.key, e.value))
            .map((x) => FadeSlideIn(
                index: x.$1,
                child: Pressable(
                  onTap: x.$2.$4,
                  child: Builder(builder: (_) {
                  final a = x.$2;
                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: LC.line)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Badge(
                        isLabelVisible: a.$5 > 0,
                        backgroundColor: LC.orange,
                        label: Text('${a.$5}'),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(color: LC.burgundySoft, shape: BoxShape.circle),
                          child: Icon(a.$1, color: LC.burgundy, size: 24),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(child: Text(a.$2, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13))),
                      Text(a.$3, maxLines: 1, style: const TextStyle(color: LC.muted, fontSize: 10.5)),
                    ]),
                  );
                  }),
                )))
            .toList(),
      ),
    );
  }

  Widget _overview(Map<String, dynamic> m, List<LolOrder> orders) {
    final from = _period == 0 ? DateTime(2000) : DateTime.now().subtract(Duration(days: _period));
    final cur = orders.where((o) => o.status != 'cancelled' && (o.createdAt ?? DateTime.now()).isAfter(from)).toList();
    final sales = cur.fold<double>(0, (s, o) => s + o.subtotal);
    final rate = (100 - toNum(m['commission'] ?? 10)) / 100;
    final customers = cur.map((o) => o.customerId).toSet().length;
    final labels = {30: 'This Month', 7: 'Last 7 Days', 0: 'All Time'};
    Widget stat(String v, String l, IconData i, Color c) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: LC.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(i, color: c, size: 22),
              const SizedBox(height: 8),
              FittedBox(child: Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
              Text(l, style: const TextStyle(color: LC.muted, fontSize: 11)),
            ]),
          ),
        );
    return Transform.translate(
      offset: Offset.zero,
      child: Column(children: [
        SectionHeader('Store Overview',
            trailing: PopupMenuButton<int>(
              onSelected: (v) => setState(() => _period = v),
              itemBuilder: (_) => labels.entries.map((e) => PopupMenuItem(value: e.key, child: Text(e.value))).toList(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: LC.line), color: Colors.white),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(labels[_period]!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                ]),
              ),
            )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            stat('${cur.length}', 'Orders', Icons.shopping_bag_rounded, LC.burgundy),
            const SizedBox(width: 8),
            stat(money(sales), 'Sales', Icons.attach_money_rounded, LC.orange),
            const SizedBox(width: 8),
            stat(money(sales * rate), 'Earnings', Icons.trending_up_rounded, LC.green),
            const SizedBox(width: 8),
            stat('$customers', 'Customers', Icons.groups_rounded, LC.blue),
          ]),
        ),
      ]),
    );
  }

  Widget _recent(List<LolOrder> orders) {
    if (orders.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: WhiteCard(
          margin: EdgeInsets.zero,
          child: Center(child: Text('Weli dalab ma jiro', style: TextStyle(color: LC.muted))),
        ),
      );
    }
    return Column(
      children: orders
          .take(4)
          .map((o) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: InkWell(
                  onTap: _openOrders,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: LC.line)),
                    child: Row(children: [
                      NetImg(o.items.isEmpty ? '' : o.items.first.image, width: 50, height: 50, radius: 12),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(o.customerName, style: const TextStyle(fontWeight: FontWeight.w900)),
                          Text('#${o.orderCode} • ${timeAgo(o.createdAt)}', style: const TextStyle(color: LC.muted, fontSize: 12)),
                        ]),
                      ),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        StatusChip(o.status),
                        const SizedBox(height: 4),
                        Text(money(o.total), style: const TextStyle(fontWeight: FontWeight.w900)),
                      ]),
                    ]),
                  ),
                ),
              ))
          .toList(),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/categories.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/merchant_service.dart';
import '../../widgets/common.dart';
import '../merchant/add_product_screen.dart';
import '../merchant/merchant_dashboard.dart';
import '../merchant/merchant_orders_screen.dart';
import '../merchant/merchant_products_screen.dart';
import 'register_merchant_screen.dart';

class AdminMerchantsScreen extends StatefulWidget {
  const AdminMerchantsScreen({super.key});

  @override
  State<AdminMerchantsScreen> createState() => _AdminMerchantsScreenState();
}

class _AdminMerchantsScreenState extends State<AdminMerchantsScreen> {
  late final Stream<List<Map<String, dynamic>>> _s = MerchantService.all();
  String _q = '';
  String _cat = 'all';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Merchants')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: LC.orange,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterMerchantScreen())),
        icon: const Icon(Icons.add_business_rounded),
        label: const Text('Register', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _s,
        builder: (context, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
          final q = _q.toLowerCase();
          final list = s.data!.where((m) {
            if (_cat != 'all' && toStr(m['category']) != _cat) return false;
            if (q.isEmpty) return true;
            return '${m['id']} ${m['name']} ${m['merchantPhone']} ${m['email']}'.toLowerCase().contains(q);
          }).toList();
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: TextField(
                onChanged: (v) => setState(() => _q = v.trim()),
                decoration: const InputDecoration(
                    isDense: true, hintText: 'Search code, name, phone…', prefixIcon: Icon(Icons.search_rounded)),
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                children: [
                  _chip('all', 'All'),
                  for (final c in lolCategories) _chip(c.id, c.name),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const EmptyState(icon: Icons.storefront_outlined, title: 'Ganacsade ma jiro', subtitle: 'Taabo Register si aad ugu darto.')
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final m = list[i];
                        final status = toStr(m['status']).isEmpty ? 'approved' : toStr(m['status']);
                        return InkWell(
                          onTap: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => AdminMerchantDetail(merchantId: m['id']))),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                                color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: LC.line)),
                            child: Row(children: [
                              ClipOval(child: NetImg(toStr(m['image']), width: 50, height: 50, placeholder: Icons.storefront_rounded)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(toStr(m['name']), style: const TextStyle(fontWeight: FontWeight.w900)),
                                  Text('${m['id']} • ${categoryById(toStr(m['category'])).name}',
                                      style: const TextStyle(color: LC.muted, fontSize: 12)),
                                  Text('Wallet ${money(toNum(m['wallet']))} • Sales ${money(toNum(m['totalSales']))}',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                ]),
                              ),
                              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                StatusChip(status),
                                const SizedBox(height: 4),
                                Text(m['isClosed'] == true ? 'Closed' : 'Open',
                                    style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: m['isClosed'] == true ? LC.red : LC.green)),
                              ]),
                            ]),
                          ),
                        );
                      },
                    ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _chip(String id, String l) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(l),
          selected: _cat == id,
          showCheckmark: false,
          labelStyle: TextStyle(color: _cat == id ? Colors.white : LC.black, fontWeight: FontWeight.w700),
          onSelected: (_) => setState(() => _cat = id),
        ),
      );
}

/// Faahfaahinta ganacsadaha — ansixi / hakii · commission · alaabtiisa ka maamul
class AdminMerchantDetail extends StatelessWidget {
  final String merchantId;
  const AdminMerchantDetail({super.key, required this.merchantId});

  void _push(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>>(
      stream: MerchantService.stream(merchantId),
      builder: (context, s) {
        final m = s.data ?? const {};
        final status = toStr(m['status']).isEmpty ? 'approved' : toStr(m['status']);
        return Scaffold(
          appBar: AppBar(title: Text(toStr(m['name']).isEmpty ? merchantId : toStr(m['name']))),
          body: !s.hasData
              ? const Center(child: CircularProgressIndicator(color: LC.burgundy))
              : ListView(padding: const EdgeInsets.all(16), children: [
                  WhiteCard(
                    margin: EdgeInsets.zero,
                    child: Row(children: [
                      ClipOval(child: NetImg(toStr(m['image']), width: 64, height: 64, placeholder: Icons.storefront_rounded)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(toStr(m['name']), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                          Text('Code: $merchantId', style: const TextStyle(color: LC.muted)),
                          const SizedBox(height: 4),
                          StatusChip(status),
                        ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  WhiteCard(
                    margin: EdgeInsets.zero,
                    child: Column(children: [
                      _row('Category', categoryById(toStr(m['category'])).name),
                      _row('Type', toStr(m['type'])),
                      _row('Owner', toStr(m['ownerName'])),
                      _row('Phone', toStr(m['merchantPhone'])),
                      _row('Email', toStr(m['email'])),
                      _row('Location', toStr(m['customerlocation'])),
                      _row('Login email', toStr(m['loginEmail'])),
                      const Divider(height: 20),
                      _row('Wallet', money(toNum(m['wallet']))),
                      _row('Total sales', money(toNum(m['totalSales']))),
                      _row('Commission earned', money(toNum(m['commissionEarned']))),
                      _row('Withdrawn', money(toNum(m['totalWithdrawn']))),
                      _row('Commission rate', '${toNum(m['commission'] ?? 10).toStringAsFixed(0)}%'),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  const SectionHeader('Manage store'),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    _btn(Icons.dashboard_rounded, 'Open Dashboard',
                        () => _push(context, MerchantDashboard(merchantId: merchantId, asAdmin: true))),
                    _btn(Icons.add_box_rounded, 'Add Product', () => _push(context, AddProductScreen(merchantId: merchantId))),
                    _btn(Icons.inventory_2_rounded, 'Products', () => _push(context, MerchantProductsScreen(merchantId: merchantId))),
                    _btn(Icons.receipt_long_rounded, 'Orders', () => _push(context, MerchantOrdersScreen(merchantId: merchantId))),
                    _btn(Icons.percent_rounded, 'Commission', () async {
                      final v = await askText(context,
                          title: 'Commission %', initial: toNum(m['commission'] ?? 10).toStringAsFixed(0), keyboard: TextInputType.number);
                      final n = double.tryParse(v ?? '');
                      if (n != null) await MerchantService.update(merchantId, {'commission': n});
                    }),
                  ]),
                  const SizedBox(height: 20),
                  if (status != 'approved')
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: LC.green),
                      onPressed: () => MerchantService.update(merchantId, {'status': 'approved', 'approved': true, 'rejectReason': ''}),
                      icon: const Icon(Icons.verified_rounded),
                      label: const Text('Approve / Activate'),
                    ),
                  if (status == 'approved')
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: LC.red, side: const BorderSide(color: LC.red)),
                      onPressed: () async {
                        final r = await askText(context, title: 'Suspend — sabab?', hint: 'reason');
                        if (r == null) return;
                        await MerchantService.update(merchantId, {'status': 'suspended', 'approved': false, 'rejectReason': r});
                      },
                      icon: const Icon(Icons.block_rounded),
                      label: const Text('Suspend merchant'),
                    ),
                ]),
        );
      },
    );
  }

  Widget _row(String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 130, child: Text(l, style: const TextStyle(color: LC.muted))),
          Expanded(child: Text(v.isEmpty ? '—' : v, style: const TextStyle(fontWeight: FontWeight.w700))),
        ]),
      );

  Widget _btn(IconData i, String l, VoidCallback onTap) => ActionChip(
        avatar: Icon(i, size: 18, color: LC.burgundy),
        label: Text(l, style: const TextStyle(fontWeight: FontWeight.w800)),
        onPressed: onTap,
      );
}

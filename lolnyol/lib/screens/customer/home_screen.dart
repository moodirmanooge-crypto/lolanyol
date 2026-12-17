import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/categories.dart';
import '../../core/collections.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/product.dart';
import '../../services/merchant_service.dart';
import '../../services/product_service.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../auth/merchant_login_screen.dart';
import 'categories_screen.dart';
import 'home_shell.dart';
import 'search_screen.dart';
import 'store_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Stream<List<Product>> _products = ProductService.latest(limit: 120);
  late final Stream<List<Map<String, dynamic>>> _stores = MerchantService.active();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _banners =
      FirebaseFirestore.instance.collection(Col.banners).where('active', isEqualTo: true).snapshots();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      drawer: const _HomeDrawer(),
      appBar: AppBar(
        leading: Builder(
          builder: (c) => IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(c).openDrawer()),
        ),
        title: const LolWordmark(size: 22),
        actions: const [CartIconButton(), SizedBox(width: 6)],
      ),
      body: StreamBuilder<List<Product>>(
        stream: _products,
        builder: (context, snap) {
          final all = snap.data ?? const <Product>[];
          final deals = all.where((p) => p.hasDiscount || p.isFlashDeal).toList()
            ..sort((a, b) => b.discountPct.compareTo(a.discountPct));
          return RefreshIndicator(
            color: LC.burgundy,
            onRefresh: () async => setState(() {}),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _search()),
                SliverToBoxAdapter(child: _bannerCarousel()),
                SliverToBoxAdapter(child: _categoryRow()),
                if (deals.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: SectionHeader('Flash Deals',
                        trailing: const Padding(padding: EdgeInsets.only(right: 4), child: Countdown()),
                        onViewAll: () => HomeShell.goTab(context, 2)),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 262,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: deals.length > 12 ? 12 : deals.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => ProductCard(deals[i], width: 150),
                      ),
                    ),
                  ),
                ],
                SliverToBoxAdapter(child: _storesRow()),
                const SliverToBoxAdapter(child: SectionHeader('Just For You')),
                if (!snap.hasData)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator(color: LC.burgundy)),
                    ),
                  )
                else if (all.isEmpty)
                  const SliverToBoxAdapter(
                    child: EmptyState(
                        icon: Icons.shopping_bag_outlined,
                        title: 'Alaab weli lama soo dhigin',
                        subtitle: 'Dhawaan ganacsatada LOLNYOL ayaa soo dhigi doona alaabtooda.'),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverGrid(
                      gridDelegate: productGridDelegate,
                      delegate: SliverChildBuilderDelegate((_, i) => ProductCard(all[i]), childCount: all.length),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _search() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen())),
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: LC.line),
              boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 3))],
            ),
            child: const Row(
              children: [
                Expanded(child: Text('Search for products, brands...', style: TextStyle(color: LC.muted))),
                Icon(Icons.search_rounded, color: LC.orange),
              ],
            ),
          ),
        ),
      );

  Widget _bannerCarousel() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _banners,
        builder: (context, s) {
          final docs = s.data?.docs ?? const [];
          final banners = docs.map((d) => d.data()).toList()
            ..sort((a, b) => toNum(a['order']).compareTo(toNum(b['order'])));
          return SizedBox(
            height: 176,
            child: PageView(
              controller: PageController(viewportFraction: 0.92),
              children: banners.isEmpty ? [const _DefaultBanner()] : banners.map((b) => _ImageBanner(b)).toList(),
            ),
          );
        },
      );

  Widget _categoryRow() => SizedBox(
        height: 96,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
          itemCount: lolCategories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 4),
          itemBuilder: (_, i) {
            final c = lolCategories[i];
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => CategoryProductsScreen(category: c))),
              child: SizedBox(
                width: 74,
                child: Column(
                  children: [
                    Icon(c.icon, size: 30, color: LC.black),
                    const SizedBox(height: 8),
                    Text(c.name.split(' ').first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            );
          },
        ),
      );

  Widget _storesRow() => StreamBuilder<List<Map<String, dynamic>>>(
        stream: _stores,
        builder: (context, s) {
          final l = s.data ?? const [];
          if (l.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Top Stores'),
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: l.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) {
                    final m = l[i];
                    return GestureDetector(
                      onTap: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => StoreScreen(merchantId: m['id']))),
                      child: SizedBox(
                        width: 72,
                        child: Column(children: [
                          Container(
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: m['isClosed'] == true ? LC.line : LC.orange, width: 2),
                            ),
                            child: ClipOval(
                              child: NetImg(toStr(m['image']), width: 60, height: 60, placeholder: Icons.storefront_rounded),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(toStr(m['name']),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      );
}

class _DefaultBanner extends StatelessWidget {
  const _DefaultBanner();

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(gradient: LC.burgundyGrad, borderRadius: BorderRadius.circular(20)),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              bottom: -30,
              child: Icon(Icons.shopping_bag_rounded, size: 190, color: Colors.white.withValues(alpha: 0.08)),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('BIG DEALS', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 14)),
                  const Text('BIGGER SAVINGS',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22)),
                  const SizedBox(height: 6),
                  const Text('Up to 50% OFF', style: TextStyle(color: Colors.white, fontSize: 16)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: const Text('SHOP NOW',
                        style: TextStyle(color: LC.burgundy, fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _ImageBanner extends StatelessWidget {
  final Map<String, dynamic> b;
  const _ImageBanner(this.b);

  @override
  Widget build(BuildContext context) {
    final mid = toStr(b['merchantId']);
    return GestureDetector(
      onTap: mid.isEmpty
          ? null
          : () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoreScreen(merchantId: mid))),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            NetImg(toStr(b['image']), radius: 20),
            if (toStr(b['title']).isNotEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                alignment: Alignment.bottomLeft,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(toStr(b['title']),
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                    if (toStr(b['subtitle']).isNotEmpty)
                      Text(toStr(b['subtitle']), style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HomeDrawer extends StatelessWidget {
  const _HomeDrawer();

  @override
  Widget build(BuildContext context) => Drawer(
        backgroundColor: Colors.white,
        child: SafeArea(
          child: ListView(
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Row(children: [
                  LolLogo(size: 46),
                  SizedBox(width: 10),
                  LolWordmark(size: 20),
                ]),
              ),
              const Divider(),
              for (final c in lolCategories)
                ListTile(
                  leading: Icon(c.icon, color: LC.burgundy),
                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                        context, MaterialPageRoute(builder: (_) => CategoryProductsScreen(category: c)));
                  },
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.storefront_rounded, color: LC.orange),
                title: const Text('Seller Center (Merchant Login)', style: TextStyle(fontWeight: FontWeight.w800)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const MerchantLoginScreen()));
                },
              ),
            ],
          ),
        ),
      );
}

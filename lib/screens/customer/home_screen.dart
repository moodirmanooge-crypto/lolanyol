import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/categories.dart';
import '../../core/collections.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/product.dart';
import '../../services/auth_service.dart';
import '../../services/merchant_service.dart';
import '../../services/product_service.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../auth/merchant_login_screen.dart';
import 'account_screen.dart' show NotificationsScreen;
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
    final w = MediaQuery.of(context).size.width;
    final flashW = ((w - 32 - 20) / 3).clamp(108.0, 170.0).toDouble();
    return Scaffold(
      backgroundColor: const Color(0xFFFCFCFD),
      drawer: const _HomeDrawer(),
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<Product>>(
          stream: _products,
          builder: (context, snap) {
            final all = snap.data ?? const <Product>[];
            final deals = all.where((p) => p.hasDiscount || p.isFlashDeal).toList()
              ..sort((a, b) => b.discountPct.compareTo(a.discountPct));
            return RefreshIndicator(
              color: LC.burgundy,
              onRefresh: () async => setState(() {}),
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  SliverToBoxAdapter(child: _topBar()),
                  SliverToBoxAdapter(child: _search()),
                  SliverToBoxAdapter(child: _bannerCarousel()),
                  const SliverToBoxAdapter(child: FadeSlideIn(index: 2, child: TrustStrip())),
                  SliverToBoxAdapter(child: _categoryTiles()),
                  if (deals.isNotEmpty) ...[
                    SliverToBoxAdapter(child: _flashHeader()),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: flashW + 112,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                          itemCount: deals.length > 15 ? 15 : deals.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (_, i) => FlashDealCard(deals[i], index: i, width: flashW),
                        ),
                      ),
                    ),
                  ],
                  SliverToBoxAdapter(child: _storesRow()),
                  SliverToBoxAdapter(
                    child: _header(Icons.diamond_outlined, 'Just For You', onViewAll: () => HomeShell.goTab(context, 1)),
                  ),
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
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                      sliver: SliverGrid(
                        gridDelegate: productGridDelegate,
                        delegate: SliverChildBuilderDelegate((_, i) => ProductCard(all[i], index: i), childCount: all.length),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Top bar: ☰ · LOLNYOL · 🔔 · 🛒 ──
  Widget _topBar() => Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
        child: Row(
          children: [
            Builder(
              builder: (c) => IconButton(
                  icon: const Icon(Icons.menu_rounded, size: 30), onPressed: () => Scaffold.of(c).openDrawer()),
            ),
            const Expanded(child: Center(child: FadeSlideIn(from: Offset(0, -0.3), child: LolHeaderLogo(height: 44)))),
            _bell(),
            const CartIconButton(),
          ],
        ),
      );

  Widget _bell() {
    if (!AuthService.isLoggedIn) {
      return IconButton(
          onPressed: () => requireLogin(context), icon: const Icon(Icons.notifications_none_rounded, size: 28));
    }
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: MerchantService.notifications(userId: AuthService.uid),
      builder: (context, s) {
        final n = (s.data ?? const []).where((e) => e['read'] != true).length;
        return IconButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
          icon: Badge(
            isLabelVisible: n > 0,
            smallSize: 10,
            backgroundColor: LC.orange,
            child: const Icon(Icons.notifications_none_rounded, size: 28),
          ),
        );
      },
    );
  }

  Widget _search() => FadeSlideIn(
        index: 1,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: Pressable(
            scale: 0.98,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen())),
            child: Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: LC.burgundy, width: 1.4),
              ),
              child: const Row(
                children: [
                  Icon(Icons.search_rounded, color: LC.burgundy, size: 28),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text('Search for products, brands, categories...',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: LC.muted, fontSize: 15)),
                  ),
                  Icon(Icons.photo_camera_outlined, color: LC.burgundy, size: 26),
                ],
              ),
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
          return _BannerCarousel(
            pages: [const _DefaultBanner(), ...banners.map((b) => _ImageBanner(b))],
          );
        },
      );

  // ── Category tiles ──
  Widget _categoryTiles() {
    final cats = lolCategories.take(5).toList();
    Widget tile(int i, IconData icon, String label, VoidCallback onTap) {
      final filled = i == 0 || i == 3;
      return Expanded(
        child: FadeSlideIn(
          index: i,
          from: const Offset(0, 0.4),
          child: Pressable(
            scale: 0.88,
            onTap: onTap,
            child: Column(children: [
              AspectRatio(
                aspectRatio: 1,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: filled ? LC.burgundy : LC.burgundySoft,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: filled
                        ? [BoxShadow(color: LC.burgundy.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))]
                        : null,
                  ),
                  child: Icon(icon, size: 32, color: filled ? Colors.white : (i == 1 || i == 4 ? LC.orange : LC.burgundy)),
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      child: Row(children: [
        for (var i = 0; i < cats.length; i++)
          tile(i, cats[i].icon, cats[i].name.split(' ').first,
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryProductsScreen(category: cats[i])))),
        tile(5, Icons.grid_view_rounded, 'More', () => HomeShell.goTab(context, 1)),
      ]),
    );
  }

  Widget _header(IconData icon, String title, {VoidCallback? onViewAll, Widget? trailing}) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 6, 10),
        child: Row(children: [
          Icon(icon, color: LC.orange, size: 26),
          const SizedBox(width: 6),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(width: 10),
          if (trailing != null) trailing,
          const Spacer(),
          if (onViewAll != null)
            TextButton(
              onPressed: onViewAll,
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Text('View All', style: TextStyle(color: LC.black, fontWeight: FontWeight.w700, fontSize: 14.5)),
                Icon(Icons.chevron_right_rounded, color: LC.orange, size: 22),
              ]),
            ),
        ]),
      );

  Widget _flashHeader() => _header(
        Icons.bolt_rounded,
        'Flash Deals',
        onViewAll: () => HomeShell.goTab(context, 2),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: LC.orangeSoft,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LC.orange, width: 1.3),
          ),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.access_time_rounded, color: LC.orange, size: 16),
            SizedBox(width: 4),
            Countdown(bordered: false),
          ]),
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
              _header(Icons.storefront_rounded, 'Top Stores'),
              SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: l.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) {
                    final m = l[i];
                    return FadeSlideIn(
                      index: i,
                      from: const Offset(0.3, 0),
                      child: Pressable(
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => StoreScreen(merchantId: m['id']))),
                        child: SizedBox(
                          width: 70,
                          child: Column(children: [
                            Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: m['isClosed'] == true
                                    ? null
                                    : const LinearGradient(colors: [LC.orange, LC.burgundy]),
                                color: m['isClosed'] == true ? LC.line : null,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                child: ClipOval(
                                  child: NetImg(toStr(m['image']), width: 56, height: 56, placeholder: Icons.storefront_rounded),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(toStr(m['name']),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                          ]),
                        ),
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

/// Banner-ada: si toos ah u rog (4s) + dhibco + scale
class _BannerCarousel extends StatefulWidget {
  final List<Widget> pages;
  const _BannerCarousel({required this.pages});

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final _pc = PageController(viewportFraction: 0.93);
  Timer? _t;
  int _i = 0;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || widget.pages.length < 2 || !_pc.hasClients) return;
      final next = (_i + 1) % widget.pages.length;
      _pc.animateToPage(next, duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 200,
        child: Stack(children: [
          PageView.builder(
            controller: _pc,
            itemCount: widget.pages.length,
            onPageChanged: (i) => setState(() => _i = i),
            itemBuilder: (_, i) => AnimatedBuilder(
              animation: _pc,
              builder: (_, child) {
                double page = _i.toDouble();
                if (_pc.hasClients && _pc.position.haveDimensions) page = _pc.page ?? page;
                final d = (page - i).abs().clamp(0.0, 1.0);
                return Transform.scale(scale: 1 - d * 0.07, child: Opacity(opacity: 1 - d * 0.35, child: child));
              },
              child: widget.pages[i],
            ),
          ),
          if (widget.pages.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.pages.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _i == i ? 18 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _i == i ? LC.orange : Colors.white70,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}

class _DefaultBanner extends StatelessWidget {
  const _DefaultBanner();

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(gradient: LC.burgundyGrad, borderRadius: BorderRadius.circular(24)),
        child: Stack(
          children: [
            // orange swoosh
            Positioned(
              right: -60,
              bottom: -70,
              child: Container(
                width: 260,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [LC.orange.withValues(alpha: 0.55), Colors.transparent]),
                ),
              ),
            ),
            // podium + products
            Positioned(
              right: 14,
              bottom: 16,
              child: Floating(
                dy: 6,
                child: SizedBox(
                  width: 150,
                  height: 150,
                  child: Stack(alignment: Alignment.bottomCenter, children: [
                    Container(
                      width: 140,
                      height: 26,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(Radius.elliptical(140, 26)),
                        gradient: const LinearGradient(colors: [Color(0xFF2A0A12), Color(0xFF4A1020)]),
                        boxShadow: [BoxShadow(color: LC.orange.withValues(alpha: 0.8), blurRadius: 18, spreadRadius: 1)],
                      ),
                    ),
                    const Positioned(bottom: 14, left: 4, child: Icon(Icons.headphones_rounded, size: 62, color: Color(0xFF1B1B1B))),
                    const Positioned(bottom: 18, left: 50, child: Icon(Icons.smartphone_rounded, size: 86, color: Color(0xFFE9E4F4))),
                    const Positioned(bottom: 14, right: 10, child: Icon(Icons.watch_rounded, size: 44, color: Color(0xFF222222))),
                  ]),
                ),
              ),
            ),
            Positioned(
              right: 14,
              top: 14,
              child: Pulse(
                child: Transform.rotate(
                  angle: -0.25,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: LC.orange, borderRadius: BorderRadius.circular(14)),
                    child: const Text('-50%', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 150, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const FittedBox(
                    child: Text('Big Deals', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 26)),
                  ),
                  const FittedBox(
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: 'Bigger ', style: TextStyle(color: Colors.white)),
                      TextSpan(text: 'Savings', style: TextStyle(color: LC.orange)),
                    ]), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 26)),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    const Text('Up to ', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(color: LC.orange, borderRadius: BorderRadius.circular(6)),
                      child: const Text('50%', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                    ),
                    const Text(' OFF', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 12),
                  Pressable(
                    onTap: () => HomeShell.goTab(context, 2),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('Shop Now', style: TextStyle(color: LC.burgundy, fontWeight: FontWeight.w900)),
                        Icon(Icons.chevron_right_rounded, color: LC.burgundy, size: 20),
                      ]),
                    ),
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
            NetImg(toStr(b['image']), radius: 24),
            if (toStr(b['title']).isNotEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                alignment: Alignment.bottomLeft,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Text(toStr(b['title']),
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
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
              const Padding(padding: EdgeInsets.all(20), child: LolHeaderLogo(height: 48)),
              const Divider(),
              for (final c in lolCategories)
                ListTile(
                  leading: Icon(c.icon, color: LC.burgundy),
                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(c.so, style: const TextStyle(fontSize: 12)),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryProductsScreen(category: c)));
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
              const SizedBox(height: 12),
              const Center(child: LolTagline(size: 10, color: LC.muted)),
            ],
          ),
        ),
      );
}

import 'package:flutter/material.dart';

import '../../core/categories.dart';
import '../../core/theme.dart';
import '../../models/product.dart';
import '../../services/product_service.dart';
import '../../widgets/common.dart';

/// ⚡ FLASH DEALS — Qiimo jaban, maanta kaliya
class DealsScreen extends StatefulWidget {
  const DealsScreen({super.key});

  @override
  State<DealsScreen> createState() => _DealsScreenState();
}

class _DealsScreenState extends State<DealsScreen> {
  late final Stream<List<Product>> _s = ProductService.latest(limit: 400);
  String _cat = 'all';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCFCFD),
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<Product>>(
          stream: _s,
          builder: (context, snap) {
            final deals = (snap.data ?? const <Product>[]).where((p) => p.hasDiscount || p.isFlashDeal).toList()
              ..sort((a, b) => b.discountPct.compareTo(a.discountPct));
            final cats = <String>{for (final p in deals) p.category}.where((c) => c.isNotEmpty).toList();
            final list = _cat == 'all' ? deals : deals.where((p) => p.category == _cat).toList();
            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
                    child: Row(children: const [
                      SizedBox(width: 48),
                      Expanded(child: Center(child: LolHeaderLogo(height: 42))),
                      CartIconButton(),
                    ]),
                  ),
                ),
                SliverToBoxAdapter(child: _hero()),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 62,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                      children: [
                        _chip('all', Icons.bolt_rounded, 'All Deals', 0),
                        for (var i = 0; i < cats.length; i++)
                          _chip(cats[i], categoryById(cats[i]).icon, categoryById(cats[i]).name.split(' ').first, i + 1),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: Row(children: [
                      const Pulse(child: Icon(Icons.bolt_rounded, color: LC.orange, size: 28)),
                      const SizedBox(width: 4),
                      const Expanded(
                        child: Text("Today's Flash Deals", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                      ),
                      Text('${list.length} items',
                          style: const TextStyle(color: LC.burgundy, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ),
                if (!snap.hasData)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator(color: LC.burgundy)),
                    ),
                  )
                else if (list.isEmpty)
                  const SliverToBoxAdapter(
                    child: EmptyState(icon: Icons.local_offer_outlined, title: 'Deals weli ma jiraan'),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    sliver: SliverGrid(
                      gridDelegate: productGridDelegate,
                      delegate: SliverChildBuilderDelegate((_, i) => ProductCard(list[i], index: i), childCount: list.length),
                    ),
                  ),
                const SliverToBoxAdapter(child: TrustStrip(margin: EdgeInsets.fromLTRB(16, 18, 16, 120))),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _hero() => FadeSlideIn(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
          padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(gradient: LC.burgundyGrad, borderRadius: BorderRadius.circular(26)),
          child: Stack(children: [
            Positioned(
              right: -30,
              bottom: -50,
              child: Container(
                width: 200,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [LC.orange.withValues(alpha: 0.6), Colors.transparent]),
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              child: Floating(
                dy: 8,
                child: Stack(clipBehavior: Clip.none, children: [
                  const Icon(Icons.card_giftcard_rounded, size: 96, color: Colors.white),
                  Positioned(
                    right: -6,
                    bottom: 6,
                    child: Transform.rotate(
                      angle: -0.5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: LC.orange, borderRadius: BorderRadius.circular(8)),
                        child: const Text('-%', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Pulse(child: Icon(Icons.bolt_rounded, color: LC.orange, size: 40)),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: 'Flash ', style: TextStyle(color: Colors.white)),
                    TextSpan(text: 'Deals', style: TextStyle(color: LC.orange)),
                  ]),
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic),
                ),
              ]),
              const Padding(
                padding: EdgeInsets.only(left: 8, bottom: 10),
                child: Text('Qiimo Jaban – Maanta Kaliya!', style: TextStyle(color: Colors.white, fontSize: 15)),
              ),
              const FittedBox(child: CountdownBoxes()),
            ]),
          ]),
        ),
      );

  Widget _chip(String id, IconData icon, String label, int i) {
    final on = _cat == id;
    return FadeSlideIn(
      index: i,
      from: const Offset(0.3, 0),
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Pressable(
          onTap: () => setState(() => _cat = id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? LC.burgundy : LC.burgundySoft,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 18, color: on ? Colors.white : LC.burgundy),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: on ? Colors.white : LC.black, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }
}

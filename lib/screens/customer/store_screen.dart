import 'package:flutter/material.dart';

import '../../core/categories.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/product.dart';
import '../../services/merchant_service.dart';
import '../../services/product_service.dart';
import '../../services/subcategory_service.dart';
import '../../widgets/common.dart';

/// Dukaanka ganacsadaha — tabs-ka subcategory (tartibka merchant-ka)
class StoreScreen extends StatefulWidget {
  final String merchantId;
  const StoreScreen({super.key, required this.merchantId});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  late final Stream<Map<String, dynamic>> _m = MerchantService.stream(widget.merchantId);
  late final Stream<List<Product>> _p = ProductService.byMerchant(widget.merchantId);
  late final Stream<List<Subcategory>> _subs = SubcategoryService.stream(widget.merchantId);
  String _tab = 'All';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<Map<String, dynamic>>(
        stream: _m,
        builder: (context, ms) {
          final m = ms.data ?? const {};
          final closed = m['isClosed'] == true;
          return StreamBuilder<List<Product>>(
            stream: _p,
            builder: (context, ps) {
              final products = ps.data ?? const <Product>[];
              return StreamBuilder<List<Subcategory>>(
                stream: _subs,
                builder: (context, ss) {
                  final tabs = SubcategoryService.tabsFor(
                      ss.data ?? const [], products.map((p) => p.subCategory).toList());
                  final list = _tab == 'All'
                      ? products
                      : products.where((p) => SubcategoryService.same(p.subCategory, _tab)).toList();
                  return CustomScrollView(
                    slivers: [
                      SliverAppBar(
                        pinned: true,
                        expandedHeight: 210,
                        backgroundColor: LC.burgundy,
                        foregroundColor: Colors.white,
                        actions: const [CartIconButton(color: Colors.white)],
                        title: Text(toStr(m['name'])),
                        flexibleSpace: FlexibleSpaceBar(
                          background: Container(
                            decoration: const BoxDecoration(gradient: LC.burgundyGrad),
                            child: SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                      child: ClipOval(
                                        child: NetImg(toStr(m['image']),
                                            width: 84, height: 84, placeholder: Icons.storefront_rounded),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(children: [
                                            Flexible(
                                              child: Text(toStr(m['name']),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                                            ),
                                            const SizedBox(width: 6),
                                            const Icon(Icons.verified_rounded, color: LC.orange, size: 18),
                                          ]),
                                          Text(categoryById(toStr(m['category'])).name,
                                              style: const TextStyle(color: Colors.white70)),
                                          const SizedBox(height: 6),
                                          Wrap(spacing: 6, runSpacing: 6, children: [
                                            _pill(closed ? 'Closed' : 'Open', closed ? LC.red : LC.green),
                                            if (toStr(m['deliveryTime']).isNotEmpty)
                                              _pill('🕒 ${m['deliveryTime']}', Colors.white24),
                                            _pill('${products.length} products', Colors.white24),
                                          ]),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (closed)
                        SliverToBoxAdapter(
                          child: Container(
                            margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: const Color(0xFFFFEBEE), borderRadius: BorderRadius.circular(14)),
                            child: Row(children: [
                              const Icon(Icons.lock_clock_rounded, color: LC.red),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  toStr(m['openingTime']).isEmpty
                                      ? 'Dukaanku hadda wuu xiran yahay — wuu dalban kartaa, marka la furo ayaa la diyaarinayaa.'
                                      : 'Dukaanku wuu xiran yahay — wuxuu furmayaa ${m['openingTime']}',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      if (toStr(m['description']).isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                            child: Text(toStr(m['description']), style: const TextStyle(color: LC.muted)),
                          ),
                        ),
                      if (tabs.isNotEmpty)
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 56,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                              children: ['All', ...tabs]
                                  .map((t) => Padding(
                                        padding: const EdgeInsets.only(right: 8),
                                        child: ChoiceChip(
                                          label: Text(t),
                                          selected: SubcategoryService.same(_tab, t),
                                          showCheckmark: false,
                                          labelStyle: TextStyle(
                                              color: SubcategoryService.same(_tab, t) ? Colors.white : LC.black,
                                              fontWeight: FontWeight.w700),
                                          onSelected: (_) => setState(() => _tab = t),
                                        ),
                                      ))
                                  .toList(),
                            ),
                          ),
                        ),
                      if (!ps.hasData)
                        const SliverFillRemaining(child: Center(child: CircularProgressIndicator(color: LC.burgundy)))
                      else if (list.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: EmptyState(icon: Icons.inventory_2_outlined, title: 'Alaab ma jirto'),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                          sliver: SliverGrid(
                            gridDelegate: productGridDelegate,
                            delegate: SliverChildBuilderDelegate((_, i) => ProductCard(list[i], index: i), childCount: list.length),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _pill(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(12)),
        child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
      );
}

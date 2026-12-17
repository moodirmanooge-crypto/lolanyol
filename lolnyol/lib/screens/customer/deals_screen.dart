import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/product.dart';
import '../../services/product_service.dart';
import '../../widgets/common.dart';

class DealsScreen extends StatefulWidget {
  const DealsScreen({super.key});

  @override
  State<DealsScreen> createState() => _DealsScreenState();
}

class _DealsScreenState extends State<DealsScreen> {
  late final Stream<List<Product>> _s = ProductService.latest(limit: 400);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Deals'), actions: const [CartIconButton()]),
      body: StreamBuilder<List<Product>>(
        stream: _s,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
          final deals = snap.data!.where((p) => p.hasDiscount || p.isFlashDeal).toList()
            ..sort((a, b) => b.discountPct.compareTo(a.discountPct));
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(gradient: LC.burgundyGrad, borderRadius: BorderRadius.circular(20)),
                  child: const Row(
                    children: [
                      Icon(Icons.bolt_rounded, color: LC.orange, size: 40),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('FLASH DEALS',
                                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                            Text('Qiimo jaban — maanta kaliya', style: TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
                      Countdown(),
                    ],
                  ),
                ),
              ),
              if (deals.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(icon: Icons.local_offer_outlined, title: 'Deals weli ma jiraan'),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverGrid(
                    gridDelegate: productGridDelegate,
                    delegate: SliverChildBuilderDelegate((_, i) => ProductCard(deals[i]), childCount: deals.length),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

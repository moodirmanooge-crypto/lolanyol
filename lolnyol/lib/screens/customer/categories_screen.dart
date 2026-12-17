import 'package:flutter/material.dart';

import '../../core/categories.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/product.dart';
import '../../services/merchant_service.dart';
import '../../services/product_service.dart';
import '../../services/subcategory_service.dart';
import '../../widgets/common.dart';
import 'store_screen.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Categories'), actions: const [CartIconButton()]),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.05,
        ),
        itemCount: lolCategories.length,
        itemBuilder: (_, i) {
          final c = lolCategories[i];
          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryProductsScreen(category: c))),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: LC.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: i.isEven ? LC.burgundySoft : LC.orangeSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(c.icon, color: i.isEven ? LC.burgundy : LC.orange, size: 28),
                  ),
                  const Spacer(),
                  Text(c.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                  Text(c.so, style: const TextStyle(color: LC.muted, fontSize: 12)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class CategoryProductsScreen extends StatefulWidget {
  final LolCategory category;
  const CategoryProductsScreen({super.key, required this.category});

  @override
  State<CategoryProductsScreen> createState() => _CategoryProductsScreenState();
}

class _CategoryProductsScreenState extends State<CategoryProductsScreen> {
  late final Stream<List<Product>> _products = ProductService.byCategory(widget.category.id);
  late final Stream<List<Map<String, dynamic>>> _stores = MerchantService.active(category: widget.category.id);
  String _sub = 'All';
  String _sort = 'new';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.name), actions: [
        PopupMenuButton<String>(
          icon: const Icon(Icons.sort_rounded),
          onSelected: (v) => setState(() => _sort = v),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'new', child: Text('Newest')),
            PopupMenuItem(value: 'low', child: Text('Price: Low → High')),
            PopupMenuItem(value: 'high', child: Text('Price: High → Low')),
            PopupMenuItem(value: 'deal', child: Text('Biggest discount')),
          ],
        ),
        const CartIconButton(),
      ]),
      body: StreamBuilder<List<Product>>(
        stream: _products,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
          final all = snap.data!;
          final subs = SubcategoryService.tabsFor(const [], all.map((p) => p.subCategory).toList());
          var list = _sub == 'All' ? List<Product>.from(all) : all.where((p) => SubcategoryService.same(p.subCategory, _sub)).toList();
          if (_sort == 'low') list.sort((a, b) => a.price.compareTo(b.price));
          if (_sort == 'high') list.sort((a, b) => b.price.compareTo(a.price));
          if (_sort == 'deal') list.sort((a, b) => b.discountPct.compareTo(a.discountPct));
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _storesRow()),
              if (subs.isNotEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 52,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      children: ['All', ...subs]
                          .map((s) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(s),
                                  selected: _sub == s,
                                  showCheckmark: false,
                                  labelStyle: TextStyle(
                                      color: _sub == s ? Colors.white : LC.black, fontWeight: FontWeight.w700),
                                  onSelected: (_) => setState(() => _sub = s),
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                ),
              if (list.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: widget.category.icon,
                    title: 'Alaab weli kuma jirto ${widget.category.name}',
                    subtitle: 'Dib u soo eeg dhawaan.',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  sliver: SliverGrid(
                    gridDelegate: productGridDelegate,
                    delegate: SliverChildBuilderDelegate((_, i) => ProductCard(list[i]), childCount: list.length),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _storesRow() => StreamBuilder<List<Map<String, dynamic>>>(
        stream: _stores,
        builder: (context, s) {
          final l = s.data ?? const [];
          if (l.isEmpty) return const SizedBox.shrink();
          return SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              itemCount: l.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ActionChip(
                avatar: CircleAvatar(
                  backgroundColor: LC.burgundySoft,
                  backgroundImage: toStr(l[i]['image']).isEmpty ? null : NetworkImage(toStr(l[i]['image'])),
                  child: toStr(l[i]['image']).isEmpty
                      ? const Icon(Icons.storefront_rounded, size: 14, color: LC.burgundy)
                      : null,
                ),
                label: Text(toStr(l[i]['name'])),
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => StoreScreen(merchantId: l[i]['id']))),
              ),
            ),
          );
        },
      );
}

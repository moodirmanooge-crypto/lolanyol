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

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  String _q = '';

  // Sawir-icon qayb kasta (weyn + yar)
  static const _art = <String, List<IconData>>{
    'fashion': [Icons.checkroom_rounded, Icons.dry_cleaning_rounded],
    'beauty': [Icons.face_retouching_natural_rounded, Icons.spa_rounded],
    'electronics': [Icons.phone_iphone_rounded, Icons.headphones_rounded],
    'home': [Icons.chair_rounded, Icons.light_rounded],
    'grocery': [Icons.shopping_basket_rounded, Icons.local_grocery_store_rounded],
    'motors': [Icons.directions_car_rounded, Icons.two_wheeler_rounded],
    'food': [Icons.lunch_dining_rounded, Icons.local_drink_rounded],
    'logistics': [Icons.inventory_2_rounded, Icons.location_on_rounded],
    'payments': [Icons.account_balance_wallet_rounded, Icons.phone_android_rounded],
  };

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final list = lolCategories
        .where((c) => q.isEmpty || c.name.toLowerCase().contains(q) || c.so.toLowerCase().contains(q))
        .toList();
    return Scaffold(
      backgroundColor: const Color(0xFFFCFCFD),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 8, 20, 28),
              decoration: const BoxDecoration(
                gradient: LC.burgundyGrad,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
              ),
              child: Stack(children: [
                Positioned(
                  right: -6,
                  bottom: 0,
                  child: Floating(
                    dy: 8,
                    child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Icon(Icons.shopping_bag_rounded, size: 74, color: Colors.white.withValues(alpha: 0.95)),
                      const Icon(Icons.shopping_bag_rounded, size: 92, color: Color(0xFFB0123C)),
                      const Icon(Icons.shopping_bag_rounded, size: 70, color: LC.orange),
                    ]),
                  ),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SizedBox(height: 10),
                  const FadeSlideIn(
                    child: Text('Categories', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(height: 4),
                  const Text('Explore all our product categories', style: TextStyle(color: Colors.white70, fontSize: 15)),
                  const SizedBox(height: 16),
                  FractionallySizedBox(
                    widthFactor: 0.66,
                    child: TextField(
                      onChanged: (v) => setState(() => _q = v.trim()),
                      decoration: InputDecoration(
                        hintText: 'Search categories...',
                        prefixIcon: const Icon(Icons.search_rounded, color: LC.black),
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                        enabledBorder:
                            OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                        focusedBorder:
                            OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
          if (list.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(icon: Icons.search_off_rounded, title: 'Qayb lama helin'),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 120),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 260,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.92,
                ),
                delegate: SliverChildBuilderDelegate((_, i) => _card(list[i], i), childCount: list.length),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(LolCategory c, int i) {
    final art = _art[c.id] ?? [c.icon, c.icon];
    final orange = i % 4 == 1 || i % 4 == 2;
    return FadeSlideIn(
      index: i,
      child: Pressable(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryProductsScreen(category: c))),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 14, offset: Offset(0, 5))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    colors: orange
                        ? const [Color(0xFFFFEEE3), Color(0xFFFFF8F3)]
                        : const [Color(0xFFFBE4EA), Color(0xFFFFF6F8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(alignment: Alignment.center, children: [
                  Positioned(
                    left: 18,
                    bottom: 8,
                    child: Icon(art[1], size: 34, color: (orange ? LC.burgundy : LC.orange).withValues(alpha: 0.9)),
                  ),
                  Floating(dy: 4, child: Icon(art[0], size: 62, color: orange ? LC.orange : LC.burgundy)),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
                  Text(c.so,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: LC.muted, fontSize: 12.5)),
                ]),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(color: orange ? LC.orange : LC.burgundy, shape: BoxShape.circle),
                child: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 22),
              ),
            ]),
            const SizedBox(height: 2),
          ]),
        ),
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
                    delegate: SliverChildBuilderDelegate((_, i) => ProductCard(list[i], index: i), childCount: list.length),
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

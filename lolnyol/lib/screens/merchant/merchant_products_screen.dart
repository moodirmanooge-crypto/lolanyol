import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/product.dart';
import '../../services/product_service.dart';
import '../../services/subcategory_service.dart';
import '../../widgets/common.dart';
import 'add_product_screen.dart';

/// MY PRODUCTS — filter qayb kasta + raadin · Available toggle · edit · delete
class MerchantProductsScreen extends StatefulWidget {
  final String merchantId;
  const MerchantProductsScreen({super.key, required this.merchantId});

  @override
  State<MerchantProductsScreen> createState() => _MerchantProductsScreenState();
}

class _MerchantProductsScreenState extends State<MerchantProductsScreen> {
  late final Stream<List<Product>> _s = ProductService.byMerchant(widget.merchantId);
  late final Stream<List<Subcategory>> _subs = SubcategoryService.stream(widget.merchantId);
  String _filter = 'All';
  String _q = '';

  void _edit([Product? p]) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => AddProductScreen(merchantId: widget.merchantId, edit: p)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Products')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: LC.burgundy,
        foregroundColor: Colors.white,
        onPressed: () => _edit(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Product', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: StreamBuilder<List<Product>>(
        stream: _s,
        builder: (context, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
          final all = s.data!;
          return StreamBuilder<List<Subcategory>>(
            stream: _subs,
            builder: (context, ss) {
              final tabs = SubcategoryService.tabsFor(ss.data ?? const [], all.map((p) => p.subCategory).toList());
              final list = all.where((p) {
                if (_filter != 'All' && !SubcategoryService.same(p.subCategory, _filter)) return false;
                if (_q.isNotEmpty && !p.name.toLowerCase().contains(_q)) return false;
                return true;
              }).toList();
              final out = all.where((p) => !p.isAvailable).length;
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: Row(children: [
                    _kpi('${all.length}', 'Products', LC.burgundy),
                    const SizedBox(width: 8),
                    _kpi('${all.length - out}', 'Available', LC.green),
                    const SizedBox(width: 8),
                    _kpi('$out', 'Out of stock', LC.red),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: TextField(
                    onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
                    decoration: const InputDecoration(
                        hintText: 'Search my products…', prefixIcon: Icon(Icons.search_rounded), isDense: true),
                  ),
                ),
                SizedBox(
                  height: 50,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                    children: ['All', ...tabs]
                        .map((t) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(t),
                                selected: SubcategoryService.same(_filter, t),
                                showCheckmark: false,
                                labelStyle: TextStyle(
                                    color: SubcategoryService.same(_filter, t) ? Colors.white : LC.black,
                                    fontWeight: FontWeight.w700),
                                onSelected: (_) => setState(() => _filter = t),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? EmptyState(
                          icon: Icons.inventory_2_outlined,
                          title: all.isEmpty ? 'Weli alaab ma soo dhigin' : 'Waxba lama helin',
                          action: all.isEmpty
                              ? SizedBox(width: 200, child: ElevatedButton(onPressed: () => _edit(), child: const Text('Add first product')))
                              : null,
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                          itemCount: list.length,
                          itemBuilder: (_, i) => _tile(list[i], tabs),
                        ),
                ),
              ]);
            },
          );
        },
      ),
    );
  }

  Widget _kpi(String v, String l, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.withValues(alpha: 0.3))),
          child: Column(children: [
            Text(v, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: c)),
            Text(l, style: const TextStyle(fontSize: 11, color: LC.muted)),
          ]),
        ),
      );

  Widget _tile(Product p, List<String> tabs) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: LC.line)),
        child: Row(children: [
          NetImg(p.image, width: 74, height: 74, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900)),
              PriceLine(p, size: 14),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: () async {
                  final v = await showModalBottomSheet<String>(
                    context: context,
                    backgroundColor: Colors.white,
                    builder: (c) => SafeArea(
                      child: ListView(shrinkWrap: true, children: [
                        const ListTile(title: Text('Move to subcategory', style: TextStyle(fontWeight: FontWeight.w900))),
                        for (final t in tabs)
                          ListTile(
                            title: Text(t),
                            trailing: SubcategoryService.same(t, p.subCategory) ? const Icon(Icons.check, color: LC.green) : null,
                            onTap: () => Navigator.pop(c, t),
                          ),
                      ]),
                    ),
                  );
                  if (v != null) await SubcategoryService.setProduct(p.id, v);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: LC.burgundySoft, borderRadius: BorderRadius.circular(8)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(p.subCategory.isEmpty ? 'No category' : p.subCategory,
                        style: const TextStyle(fontSize: 11.5, color: LC.burgundy, fontWeight: FontWeight.w700)),
                    const Icon(Icons.arrow_drop_down_rounded, size: 16, color: LC.burgundy),
                  ]),
                ),
              ),
            ]),
          ),
          Column(children: [
            Switch(value: p.isAvailable, onChanged: (v) => ProductService.setAvailable(p.id, v)),
            Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _edit(p),
                  icon: const Icon(Icons.edit_rounded, color: LC.burgundy, size: 20)),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () async {
                  if (await confirmDialog(context, title: 'Delete "${p.name}"?', yes: 'Delete', danger: true)) {
                    await ProductService.delete(p.id);
                    if (mounted) snack(context, 'Product deleted');
                  }
                },
                icon: const Icon(Icons.delete_outline_rounded, color: LC.red, size: 20),
              ),
            ]),
          ]),
        ]),
      );
}

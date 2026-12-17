// SUBCATEGORIES — merchant-ku qaybihiisa ayuu sameeyaa / beddelaa / tirtiraa /
// kala hormariyaa (drag). Customer-ku tabs-ka dukaanka isla tartibkan ayuu arkaa.
import 'package:flutter/material.dart';

import '../../core/categories.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/product.dart';
import '../../services/merchant_service.dart';
import '../../services/product_service.dart';
import '../../services/subcategory_service.dart';
import '../../widgets/common.dart';

class MerchantSubcategoriesScreen extends StatefulWidget {
  final String merchantId;
  const MerchantSubcategoriesScreen({super.key, required this.merchantId});

  @override
  State<MerchantSubcategoriesScreen> createState() => _MerchantSubcategoriesScreenState();
}

class _MerchantSubcategoriesScreenState extends State<MerchantSubcategoriesScreen> {
  late final Stream<List<Subcategory>> _subs = SubcategoryService.stream(widget.merchantId);
  late final Stream<List<Product>> _products = ProductService.byMerchant(widget.merchantId);
  late final Stream<Map<String, dynamic>> _m = MerchantService.stream(widget.merchantId);
  List<Subcategory>? _local;

  String get mid => widget.merchantId;

  Future<void> _add([String? preset]) async {
    final n = preset ?? await askText(context, title: 'New Subcategory', hint: 'e.g. Shoes, Pizza, Smart Phones');
    if (n == null) return;
    final err = await SubcategoryService.add(mid, n);
    if (mounted) err == null ? snack(context, '✅ "${SubcategoryService.clean(n)}" waa la sameeyay', ok: true) : snack(context, err);
  }

  Future<void> _rename(Subcategory s) async {
    final n = await askText(context, title: 'Rename', initial: s.name);
    if (n == null || SubcategoryService.clean(n) == s.name) return;
    final err = await SubcategoryService.rename(mid, s, n);
    if (mounted) err == null ? snack(context, '✅ Waa la beddelay', ok: true) : snack(context, err);
  }

  Future<void> _delete(Subcategory s, int count) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete "${s.name}"?',
      body: count > 0
          ? '$count product ayaa qaybtan ku jira. Alaabta lama tirtirayo — waxay ku jiri doontaa "All" kaliya.'
          : 'Qaybtan alaab kuma jirto.',
      yes: 'Delete',
      danger: true,
    );
    if (!ok) return;
    await SubcategoryService.remove(mid, s);
    if (mounted) snack(context, 'Waa la tirtiray');
  }

  Future<void> _assign(Subcategory s, List<Product> products) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
        builder: (_) => _AssignSheet(sub: s, products: products),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subcategories')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: LC.burgundy,
        foregroundColor: Colors.white,
        onPressed: () => _add(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Subcategory', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: StreamBuilder<Map<String, dynamic>>(
        stream: _m,
        builder: (context, ms) {
          final cat = categoryById(toStr(ms.data?['category']));
          return StreamBuilder<List<Product>>(
            stream: _products,
            builder: (context, ps) {
              final products = ps.data ?? const <Product>[];
              return StreamBuilder<List<Subcategory>>(
                stream: _subs,
                builder: (context, ss) {
                  if (!ss.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
                  final subs = _local ?? ss.data!;
                  int countOf(Subcategory s) => products.where((p) => SubcategoryService.same(p.subCategory, s.name)).length;
                  final none = products.where((p) => SubcategoryService.clean(p.subCategory).isEmpty).length;
                  final have = subs.map((e) => SubcategoryService.key(e.name)).toSet();
                  final tips = cat.subs.where((t) => !have.contains(SubcategoryService.key(t))).toList();
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(gradient: LC.burgundyGrad, borderRadius: BorderRadius.circular(20)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            _pill('${subs.length}', 'Subcategories'),
                            const SizedBox(width: 10),
                            _pill('${products.length}', 'Products'),
                            const SizedBox(width: 10),
                            _pill('$none', 'No category'),
                          ]),
                          const SizedBox(height: 12),
                          const Text(
                            '• Samee qaybahaaga\n• Qayb taabo → dooro alaabta ku jirta\n• Jiid ⠿ si aad u kala hormariso — customer-ku isla tartibkan ayuu arkaa',
                            style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.5),
                          ),
                        ]),
                      ),
                      if (tips.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text('Suggested for ${cat.name}:',
                            style: const TextStyle(color: LC.muted, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final t in tips)
                            ActionChip(
                              avatar: const Icon(Icons.add, size: 16, color: LC.burgundy),
                              label: Text(t),
                              onPressed: () => _add(t),
                            ),
                        ]),
                      ],
                      const SizedBox(height: 16),
                      if (subs.isEmpty)
                        const EmptyState(icon: Icons.category_outlined, title: 'Wali qayb ma jirto')
                      else
                        ReorderableListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          buildDefaultDragHandles: false,
                          itemCount: subs.length,
                          onReorder: (from, to) async {
                            final l = List<Subcategory>.from(subs);
                            if (to > from) to--;
                            l.insert(to, l.removeAt(from));
                            setState(() => _local = l);
                            await SubcategoryService.reorder(mid, l);
                            if (mounted) setState(() => _local = null);
                          },
                          itemBuilder: (_, i) {
                            final s = subs[i];
                            final n = countOf(s);
                            return Container(
                              key: ValueKey(s.id),
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: LC.line),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
                                leading: ReorderableDragStartListener(
                                  index: i,
                                  child: Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(color: LC.burgundySoft, borderRadius: BorderRadius.circular(12)),
                                    child: const Icon(Icons.drag_indicator_rounded, color: LC.burgundy),
                                  ),
                                ),
                                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w900)),
                                subtitle: Text('$n product${n == 1 ? '' : 's'} • tap to add products',
                                    style: const TextStyle(color: LC.muted, fontSize: 12)),
                                onTap: () => _assign(s, products),
                                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                  IconButton(
                                      onPressed: () => _rename(s), icon: const Icon(Icons.edit_rounded, color: LC.burgundy)),
                                  IconButton(
                                      onPressed: () => _delete(s, n),
                                      icon: const Icon(Icons.delete_outline_rounded, color: LC.red)),
                                ]),
                              ),
                            );
                          },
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

  Widget _pill(String v, String l) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            Text(v, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
            Text(l, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ]),
        ),
      );
}

class _AssignSheet extends StatefulWidget {
  final Subcategory sub;
  final List<Product> products;
  const _AssignSheet({required this.sub, required this.products});

  @override
  State<_AssignSheet> createState() => _AssignSheetState();
}

class _AssignSheetState extends State<_AssignSheet> {
  late final Set<String> _sel =
      widget.products.where((p) => SubcategoryService.same(p.subCategory, widget.sub.name)).map((p) => p.id).toSet();
  late final Set<String> _orig = Set.of(_sel);
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    for (final p in widget.products) {
      final was = _orig.contains(p.id), now = _sel.contains(p.id);
      if (was == now) continue;
      await SubcategoryService.setProduct(p.id, now ? widget.sub.name : '');
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.8,
          child: Column(children: [
            const SizedBox(height: 10),
            Container(width: 44, height: 5, decoration: BoxDecoration(color: LC.line, borderRadius: BorderRadius.circular(3))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Row(children: [
                const Icon(Icons.category_rounded, color: LC.burgundy),
                const SizedBox(width: 8),
                Expanded(child: Text(widget.sub.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900))),
                Text('${_sel.length} selected', style: const TextStyle(color: LC.muted)),
              ]),
            ),
            const Divider(),
            Expanded(
              child: widget.products.isEmpty
                  ? const Center(child: Text('Wali alaab ma jirto', style: TextStyle(color: LC.muted)))
                  : ListView.builder(
                      itemCount: widget.products.length,
                      itemBuilder: (_, i) {
                        final p = widget.products[i];
                        return CheckboxListTile(
                          value: _sel.contains(p.id),
                          activeColor: LC.burgundy,
                          onChanged: (v) => setState(() => v == true ? _sel.add(p.id) : _sel.remove(p.id)),
                          secondary: NetImg(p.image, width: 46, height: 46, radius: 10),
                          title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text(p.subCategory.isEmpty ? 'No category' : p.subCategory,
                              style: const TextStyle(fontSize: 12, color: LC.muted)),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : const Text('Save'),
                ),
              ),
            ),
          ]),
        ),
      );
}

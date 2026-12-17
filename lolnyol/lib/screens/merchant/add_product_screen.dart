// ADD / EDIT PRODUCT — LOLNYOL Seller
//  • Sawirro badan (mobile) — bytes → Storage: lolnyol_product_images/{merchantId}/
//  • Subcategory: qaybaha merchant-ka + "+ New" + talooyin category-ga
//  • Qiimaha hore (Before price) → Deals · Flash deal · Available / Out of stock
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/categories.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/product.dart';
import '../../services/merchant_service.dart';
import '../../services/product_service.dart';
import '../../services/subcategory_service.dart';
import '../../widgets/common.dart';
import 'merchant_subcategories_screen.dart';

class AddProductScreen extends StatefulWidget {
  final String merchantId;
  final Product? edit;
  const AddProductScreen({super.key, required this.merchantId, this.edit});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _Img {
  final String? url;
  final Uint8List? bytes;
  _Img({this.url, this.bytes});
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _old = TextEditingController();
  final _stock = TextEditingController();
  final _desc = TextEditingController();
  final List<_Img> _images = [];
  late final Stream<List<Subcategory>> _subs = SubcategoryService.stream(widget.merchantId);
  late final Stream<Map<String, dynamic>> _merchant = MerchantService.stream(widget.merchantId);
  Map<String, dynamic> _m = const {};
  String? _sub;
  bool _available = true, _flash = false, _busy = false;
  double _progress = 0;

  bool get _isEdit => widget.edit != null;

  @override
  void initState() {
    super.initState();
    final p = widget.edit;
    if (p != null) {
      _name.text = p.name;
      _price.text = p.price.toString();
      _old.text = p.oldPrice?.toString() ?? '';
      _stock.text = p.stock > 0 ? '${p.stock}' : '';
      _desc.text = p.description;
      _images.addAll(p.images.map((u) => _Img(url: u)));
      _sub = p.subCategory.isEmpty ? null : p.subCategory;
      _available = p.isAvailable;
      _flash = p.isFlashDeal;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _price, _old, _stock, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 85, maxWidth: 1600);
    if (picked.isEmpty) return;
    final list = <_Img>[];
    for (final x in picked) {
      list.add(_Img(bytes: await x.readAsBytes()));
    }
    if (mounted) setState(() => _images.addAll(list));
  }

  Future<void> _camera() async {
    final x = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 85, maxWidth: 1600);
    if (x == null) return;
    final b = await x.readAsBytes();
    if (mounted) setState(() => _images.add(_Img(bytes: b)));
  }

  Future<void> _newSub([String? preset]) async {
    final name = preset ?? await askText(context, title: 'New Subcategory', hint: 'e.g. Shoes, Pizza, Smart Phones');
    if (name == null || SubcategoryService.clean(name).isEmpty) return;
    final err = await SubcategoryService.add(widget.merchantId, name);
    if (err != null && !err.contains('horay')) {
      if (mounted) snack(context, err);
      return;
    }
    if (mounted) setState(() => _sub = SubcategoryService.clean(name));
  }

  Future<void> _save() async {
    if (_images.isEmpty) return snack(context, 'Dooro ugu yaraan hal sawir');
    if (_name.text.trim().isEmpty) return snack(context, 'Qor magaca alaabta');
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    if (price == null || price <= 0) return snack(context, 'Qor qiime sax ah');
    final old = double.tryParse(_old.text.trim().replaceAll(',', '.'));
    if (old != null && old > 0 && old <= price) return snack(context, 'Qiimaha hore waa inuu ka badnaadaa qiimaha cusub');
    if (_sub == null || _sub!.isEmpty) return snack(context, 'Dooro subcategory');

    setState(() {
      _busy = true;
      _progress = 0;
    });
    try {
      final urls = <String>[];
      final toUpload = _images.where((i) => i.bytes != null).length;
      var done = 0;
      for (var i = 0; i < _images.length; i++) {
        final img = _images[i];
        if (img.url != null) {
          urls.add(img.url!);
        } else {
          urls.add(await ProductService.uploadImage(widget.merchantId, img.bytes!, i));
          done++;
          if (mounted) setState(() => _progress = done / (toUpload == 0 ? 1 : toUpload));
        }
      }
      await ProductService.save(id: widget.edit?.id, data: {
        'name': _name.text.trim(),
        'nameLower': _name.text.trim().toLowerCase(),
        'price': price,
        'oldPrice': (old != null && old > price) ? old : null,
        'stock': int.tryParse(_stock.text.trim()) ?? 0,
        'description': _desc.text.trim(),
        'image': urls.first,
        'images': urls,
        'merchantId': widget.merchantId,
        'merchantName': toStr(_m['name']),
        'category': toStr(_m['category']).isEmpty ? 'fashion' : toStr(_m['category']),
        'subCategory': SubcategoryService.clean(_sub!),
        'isAvailable': _available,
        'isFlashDeal': _flash,
      });
      if (!mounted) return;
      snack(context, _isEdit ? 'Product updated ✅' : 'Product added ✅', ok: true);
      Navigator.pop(context);
    } catch (e) {
      if (mounted) snack(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _section(String title, IconData icon, Widget child, {Widget? trailing}) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LC.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: LC.burgundy, size: 22),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900))),
            if (trailing != null) trailing,
          ]),
          const SizedBox(height: 12),
          child,
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>>(
      stream: _merchant,
      builder: (context, ms) {
        _m = ms.data ?? const {};
        final cat = categoryById(toStr(_m['category']));
        return Scaffold(
          appBar: AppBar(title: Text(_isEdit ? 'Edit Product' : 'Add Product')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _section(
                'Product Images',
                Icons.photo_library_rounded,
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (var i = 0; i < _images.length; i++)
                    Stack(clipBehavior: Clip.none, children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: _images[i].bytes != null
                            ? Image.memory(_images[i].bytes!, width: 92, height: 92, fit: BoxFit.cover)
                            : NetImg(_images[i].url!, width: 92, height: 92),
                      ),
                      if (i == 0)
                        Positioned(
                          left: 4,
                          bottom: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: LC.burgundy, borderRadius: BorderRadius.circular(6)),
                            child: const Text('MAIN', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
                          ),
                        ),
                      Positioned(
                        right: -6,
                        top: -6,
                        child: GestureDetector(
                          onTap: _busy ? null : () => setState(() => _images.removeAt(i)),
                          child: const CircleAvatar(
                              radius: 12, backgroundColor: LC.red, child: Icon(Icons.close, size: 14, color: Colors.white)),
                        ),
                      ),
                    ]),
                  _addTile(Icons.add_photo_alternate_rounded, 'Gallery', _pick),
                  _addTile(Icons.photo_camera_rounded, 'Camera', _camera),
                ]),
                trailing: Text('${_images.length} selected', style: const TextStyle(color: LC.muted, fontSize: 12.5)),
              ),
              _section(
                'Product Details',
                Icons.edit_note_rounded,
                Column(children: [
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Product name', prefixIcon: Icon(Icons.shopping_bag_outlined)),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _price,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Price (USD)', prefixIcon: Icon(Icons.attach_money_rounded)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _old,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Before price', hintText: 'optional'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Stock quantity (optional)', prefixIcon: Icon(Icons.inventory_outlined)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _desc,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Description', alignLabelWithHint: true),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _available,
                    onChanged: (v) => setState(() => _available = v),
                    title: Text(_available ? 'Available' : 'Out of stock',
                        style: TextStyle(fontWeight: FontWeight.w800, color: _available ? LC.green : LC.red)),
                    subtitle: const Text('Customer-ku wuu arkaa', style: TextStyle(fontSize: 12)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _flash,
                    onChanged: (v) => setState(() => _flash = v),
                    title: const Text('⚡ Flash Deal', style: TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: const Text('Ka muuqo Deals-ka bogga hore', style: TextStyle(fontSize: 12)),
                  ),
                ]),
              ),
              StreamBuilder<List<Subcategory>>(
                stream: _subs,
                builder: (context, s) {
                  final mine = s.data ?? const <Subcategory>[];
                  final have = mine.map((e) => SubcategoryService.key(e.name)).toSet();
                  final tips = cat.subs.where((t) => !have.contains(SubcategoryService.key(t))).toList();
                  return _section(
                    'Subcategory',
                    Icons.category_rounded,
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (!s.hasData)
                        const LinearProgressIndicator(color: LC.burgundy)
                      else
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final x in mine)
                            ChoiceChip(
                              label: Text(x.name),
                              selected: _sub != null && SubcategoryService.same(_sub!, x.name),
                              checkmarkColor: Colors.white,
                              labelStyle: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: _sub != null && SubcategoryService.same(_sub!, x.name) ? Colors.white : LC.black,
                              ),
                              onSelected: (_) => setState(() => _sub = x.name),
                            ),
                          ActionChip(
                            avatar: const Icon(Icons.add_rounded, color: Colors.white, size: 18),
                            label: const Text('New', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                            backgroundColor: LC.orange,
                            side: BorderSide.none,
                            onPressed: () => _newSub(),
                          ),
                        ]),
                      if (tips.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(mine.isEmpty ? 'Suggested — taabo si aad u isticmaasho:' : 'Suggested (${cat.name}):',
                            style: const TextStyle(color: LC.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final t in tips)
                            ActionChip(
                              avatar: const Icon(Icons.add, size: 16, color: LC.burgundy),
                              label: Text(t),
                              onPressed: () => _newSub(t),
                            ),
                        ]),
                      ],
                    ]),
                    trailing: TextButton(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => MerchantSubcategoriesScreen(merchantId: widget.merchantId))),
                      child: const Text('Manage'),
                    ),
                  );
                },
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: ElevatedButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4)),
                        const SizedBox(width: 12),
                        Text('Uploading ${(_progress * 100).round()}%'),
                      ])
                    : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.check_circle_rounded),
                        const SizedBox(width: 8),
                        Text(_isEdit ? 'Save Changes' : 'Save Product'),
                      ]),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _addTile(IconData icon, String label, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _busy ? null : onTap,
        child: Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: LC.burgundySoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: LC.burgundy.withValues(alpha: 0.4), width: 1.4),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: LC.burgundy, size: 26),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: LC.burgundy, fontWeight: FontWeight.w800, fontSize: 12)),
          ]),
        ),
      );
}

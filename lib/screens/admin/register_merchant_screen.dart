import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/categories.dart';
import '../../core/collections.dart';
import '../../core/theme.dart';
import '../../services/merchant_service.dart';

/// ADMIN → Register Merchant
/// Waxay sameysaa: lolnyol_merchants/{CODE}  (category, commission, wallet,
/// merchantPhone, email, customerlocation, sub_category, type, isClosed…)
/// + Auth account (Code + Password) + lolnyol_users/{uid} role=merchant
/// + qaybaha (subcategories) bilowga ah ee category-ga.
class RegisterMerchantScreen extends StatefulWidget {
  const RegisterMerchantScreen({super.key});

  @override
  State<RegisterMerchantScreen> createState() => _RegisterMerchantScreenState();
}

class _RegisterMerchantScreenState extends State<RegisterMerchantScreen> {
  final _code = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  final _owner = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _location = TextEditingController();
  final _type = TextEditingController(text: 'all');
  final _commission = TextEditingController(text: AppConfig.defaultCommission.toStringAsFixed(0));
  final _delivery = TextEditingController(text: '30 - 45 mins');
  String _category = lolCategories.first.id;
  final Set<String> _seed = {};
  bool _busy = false;
  final _form = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _seed.addAll(categoryById(_category).subs);
    MerchantService.generateCode().then((c) {
      if (mounted) setState(() => _code.text = c);
    });
    _pass.text = _randomPass();
  }

  String _randomPass() {
    final n = DateTime.now().microsecondsSinceEpoch;
    return 'LN${(n % 900000 + 100000)}';
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final code = _code.text.trim().toUpperCase();
      await MerchantService.register(
        code: code,
        password: _pass.text.trim(),
        seedSubcategories: _seed.toList(),
        data: {
          'name': _name.text.trim(),
          'ownerName': _owner.text.trim(),
          'merchantPhone': _phone.text.trim(),
          'email': _email.text.trim(),
          'customerlocation': _location.text.trim(),
          'category': _category,
          'sub_category': _category,
          'type': _type.text.trim().isEmpty ? 'all' : _type.text.trim().toLowerCase(),
          'commission': double.tryParse(_commission.text.trim()) ?? AppConfig.defaultCommission,
          'deliveryTime': _delivery.text.trim(),
          'openingTime': '',
          'description': '',
          'image': '',
        },
      );
      if (_logo != null) {
        final url = await MerchantService.uploadImage(code, _logo!);
        await MerchantService.update(code, {'image': url});
      }
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (d) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Text('✅ Merchant registered', style: TextStyle(fontWeight: FontWeight.w900)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_name.text.trim(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),
            _copyRow('Merchant Code', code),
            _copyRow('Password', _pass.text.trim()),
            const SizedBox(height: 8),
            const Text('U dir ganacsadaha → Seller Center → Merchant Login', style: TextStyle(color: LC.muted, fontSize: 12.5)),
          ]),
          actions: [
            ElevatedButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(
                    text: 'LOLNYOL Seller Center\nStore: ${_name.text.trim()}\nMerchant Code: $code\nPassword: ${_pass.text.trim()}'));
                Navigator.pop(d);
              },
              child: const Text('Copy all & close'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: LC.red, content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Uint8List? _logo;

  Widget _copyRow(String l, String v) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: LC.bg, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l, style: const TextStyle(color: LC.muted, fontSize: 11.5)),
              Text(v, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: 1)),
            ]),
          ),
          IconButton(onPressed: () => Clipboard.setData(ClipboardData(text: v)), icon: const Icon(Icons.copy_rounded, size: 18)),
        ]),
      );

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  @override
  Widget build(BuildContext context) {
    final cat = categoryById(_category);
    return Scaffold(
      appBar: AppBar(title: const Text('Register Merchant')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: GestureDetector(
                onTap: () async {
                  final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 900);
                  if (x != null) {
                    final b = await x.readAsBytes();
                    setState(() => _logo = b);
                  }
                },
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: LC.burgundySoft,
                  backgroundImage: _logo == null ? null : MemoryImage(_logo!),
                  child: _logo == null ? const Icon(Icons.add_a_photo_rounded, color: LC.burgundy) : null,
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Center(child: Text('Store logo (optional)', style: TextStyle(color: LC.muted, fontSize: 12))),
            const SizedBox(height: 18),
            _title('Login (Seller Center)'),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  validator: _req,
                  decoration: InputDecoration(
                    labelText: 'Merchant Code',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.refresh_rounded),
                      onPressed: () async {
                        final c = await MerchantService.generateCode();
                        setState(() => _code.text = c);
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _pass,
                  validator: (v) => (v ?? '').trim().length < 6 ? 'Min 6' : null,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.casino_rounded),
                      onPressed: () => setState(() => _pass.text = _randomPass()),
                    ),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 18),
            _title('Store'),
            TextFormField(controller: _name, validator: _req, decoration: const InputDecoration(labelText: 'Store name')),
            const SizedBox(height: 12),
            TextFormField(controller: _owner, decoration: const InputDecoration(labelText: 'Owner name')),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _phone,
                  validator: _req,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Merchant phone'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            TextFormField(controller: _location, decoration: const InputDecoration(labelText: 'Location (e.g. Hodan, Mogadishu)')),
            const SizedBox(height: 18),
            _title('Category & business'),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: lolCategories
                  .map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Row(children: [Icon(c.icon, size: 18, color: LC.burgundy), const SizedBox(width: 8), Text(c.name)]),
                      ))
                  .toList(),
              onChanged: (v) => setState(() {
                _category = v!;
                _seed
                  ..clear()
                  ..addAll(categoryById(v).subs);
              }),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(controller: _type, decoration: const InputDecoration(labelText: 'Type (all / women / men…)')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _commission,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Commission %'),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            TextFormField(controller: _delivery, decoration: const InputDecoration(labelText: 'Delivery time')),
            const SizedBox(height: 18),
            _title('Starting subcategories (merchant-ku wuu beddeli karaa)'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in cat.subs)
                FilterChip(
                  label: Text(s),
                  selected: _seed.contains(s),
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(color: _seed.contains(s) ? Colors.white : LC.black, fontWeight: FontWeight.w700),
                  onSelected: (v) => setState(() => v ? _seed.add(s) : _seed.remove(s)),
                ),
            ]),
            const SizedBox(height: 26),
            ElevatedButton.icon(
              onPressed: _busy ? null : _save,
              icon: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.how_to_reg_rounded),
              label: const Text('Register Merchant'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: LC.burgundy)),
      );
}

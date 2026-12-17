import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/categories.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/merchant_service.dart';
import '../../widgets/common.dart';

class StoreProfileScreen extends StatefulWidget {
  final String merchantId;
  const StoreProfileScreen({super.key, required this.merchantId});

  @override
  State<StoreProfileScreen> createState() => _StoreProfileScreenState();
}

class _StoreProfileScreenState extends State<StoreProfileScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _location = TextEditingController();
  final _delivery = TextEditingController();
  final _desc = TextEditingController();
  Map<String, dynamic> _m = const {};
  bool _loaded = false, _busy = false;

  @override
  void initState() {
    super.initState();
    MerchantService.col.doc(widget.merchantId).get().then((s) {
      final d = s.data() ?? {};
      setState(() {
        _m = d;
        _name.text = toStr(d['name']);
        _phone.text = toStr(d['merchantPhone']);
        _email.text = toStr(d['email']);
        _location.text = toStr(d['customerlocation']);
        _delivery.text = toStr(d['deliveryTime']);
        _desc.text = toStr(d['description']);
        _loaded = true;
      });
    });
  }

  Future<void> _logo() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 900);
    if (x == null) return;
    final url = await MerchantService.uploadImage(widget.merchantId, await x.readAsBytes());
    await MerchantService.update(widget.merchantId, {'image': url});
    setState(() => _m = {..._m, 'image': url});
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await MerchantService.update(widget.merchantId, {
        'name': _name.text.trim(),
        'merchantPhone': _phone.text.trim(),
        'email': _email.text.trim(),
        'customerlocation': _location.text.trim(),
        'deliveryTime': _delivery.text.trim(),
        'description': _desc.text.trim(),
      });
      if (mounted) {
        snack(context, 'Store updated ✅', ok: true);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) snack(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Store Profile')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: LC.burgundy))
          : ListView(padding: const EdgeInsets.all(16), children: [
              Center(
                child: GestureDetector(
                  onTap: _logo,
                  child: Stack(children: [
                    ClipOval(child: NetImg(toStr(_m['image']), width: 100, height: 100, placeholder: Icons.storefront_rounded)),
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(radius: 16, backgroundColor: LC.orange, child: Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white)),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text('Code: ${widget.merchantId} • ${categoryById(toStr(_m['category'])).name}',
                    style: const TextStyle(color: LC.muted)),
              ),
              const SizedBox(height: 20),
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Store name')),
              const SizedBox(height: 12),
              TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Store phone')),
              const SizedBox(height: 12),
              TextField(controller: _email, decoration: const InputDecoration(labelText: 'Contact email')),
              const SizedBox(height: 12),
              TextField(controller: _location, decoration: const InputDecoration(labelText: 'Location (e.g. Hodan, Mogadishu)')),
              const SizedBox(height: 12),
              TextField(controller: _delivery, decoration: const InputDecoration(labelText: 'Delivery time (e.g. 30 - 45 mins)')),
              const SizedBox(height: 12),
              TextField(controller: _desc, maxLines: 3, decoration: const InputDecoration(labelText: 'About the store')),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : const Text('Save'),
              ),
            ]),
    );
  }
}

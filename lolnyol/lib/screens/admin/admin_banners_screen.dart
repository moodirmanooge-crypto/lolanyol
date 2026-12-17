import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/collections.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../widgets/common.dart';

/// Banner-ada bogga hore (lolnyol_banners) — sawir + cinwaan + dukaan (optional)
class AdminBannersScreen extends StatefulWidget {
  const AdminBannersScreen({super.key});

  @override
  State<AdminBannersScreen> createState() => _AdminBannersScreenState();
}

class _AdminBannersScreenState extends State<AdminBannersScreen> {
  final _col = FirebaseFirestore.instance.collection(Col.banners);
  bool _busy = false;

  Future<void> _add() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1800);
    if (x == null || !mounted) return;
    final title = await askText(context, title: 'Banner title (optional)', hint: 'BIG DEALS — Up to 50% OFF');
    if (!mounted) return;
    final mid = await askText(context, title: 'Merchant code (optional)', hint: 'A1234 — taabo → dukaanka');
    setState(() => _busy = true);
    try {
      final ref = FirebaseStorage.instance.ref().child(StorageDir.banners).child('${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putData(await x.readAsBytes(), SettableMetadata(contentType: 'image/jpeg'));
      final url = await ref.getDownloadURL();
      final n = (await _col.get()).docs.length;
      await _col.add({
        'image': url,
        'title': (title ?? '').trim(),
        'subtitle': '',
        'merchantId': (mid ?? '').trim().toUpperCase(),
        'active': true,
        'order': n,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) snack(context, 'Banner added ✅', ok: true);
    } catch (e) {
      if (mounted) snack(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home Banners')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: LC.burgundy,
        foregroundColor: Colors.white,
        onPressed: _busy ? null : _add,
        icon: _busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.add_photo_alternate_rounded),
        label: const Text('Add banner'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _col.snapshots(),
        builder: (context, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
          final docs = s.data!.docs.toList()..sort((a, b) => toNum(a.data()['order']).compareTo(toNum(b.data()['order'])));
          if (docs.isEmpty) {
            return const EmptyState(
                icon: Icons.campaign_outlined,
                title: 'Banner ma jiro',
                subtitle: 'Bogga hore wuxuu muujinayaa banner-ka caadiga ah (BIG DEALS).');
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = docs[i];
              final b = d.data();
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: LC.line)),
                child: Column(children: [
                  AspectRatio(aspectRatio: 2.2, child: NetImg(toStr(b['image']), radius: 18)),
                  ListTile(
                    title: Text(toStr(b['title']).isEmpty ? '(no title)' : toStr(b['title']),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(toStr(b['merchantId']).isEmpty ? 'No link' : 'Store: ${b['merchantId']}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Switch(value: b['active'] == true, onChanged: (v) => d.reference.update({'active': v})),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: LC.red),
                        onPressed: () async {
                          if (await confirmDialog(context, title: 'Delete banner?', yes: 'Delete', danger: true)) {
                            await d.reference.delete();
                          }
                        },
                      ),
                    ]),
                  ),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/product.dart';
import '../../services/product_service.dart';
import '../../widgets/common.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final Stream<List<Product>> _all = ProductService.latest(limit: 500);
  final _c = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _c,
            autofocus: true,
            onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search for products, brands...',
              isDense: true,
              prefixIcon: const Icon(Icons.search_rounded, color: LC.orange),
              suffixIcon: _q.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _c.clear();
                        setState(() => _q = '');
                      }),
            ),
          ),
        ),
      ),
      body: StreamBuilder<List<Product>>(
        stream: _all,
        builder: (context, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
          if (_q.isEmpty) {
            return const EmptyState(icon: Icons.search_rounded, title: 'Maxaad raadinaysaa?', subtitle: 'Qor magaca alaabta, dukaanka ama qaybta.');
          }
          final r = s.data!.where((p) {
            final hay = '${p.name} ${p.description} ${p.subCategory} ${p.category} ${p.merchantName}'.toLowerCase();
            return _q.split(' ').every(hay.contains);
          }).toList();
          if (r.isEmpty) return EmptyState(icon: Icons.search_off_rounded, title: 'Waxba lagama helin "$_q"');
          return ProductGrid(r, padding: const EdgeInsets.all(16));
        },
      ),
    );
  }
}

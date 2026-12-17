import 'package:flutter/material.dart';

import '../../core/categories.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/product.dart';
import '../../services/cart_service.dart';
import '../../services/merchant_service.dart';
import '../../services/product_service.dart';
import '../../widgets/common.dart';
import 'cart_screen.dart';
import 'store_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  final Product? initial;
  final String? heroTag;
  const ProductDetailScreen({super.key, required this.productId, this.initial, this.heroTag});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final Stream<Product?> _s = ProductService.one(widget.productId);
  int _qty = 1;
  int _page = 0;
  bool _busy = false;

  Future<void> _add(Product p, {bool buy = false}) async {
    if (!await requireLogin(context)) return;
    setState(() => _busy = true);
    try {
      await CartService.add(p, qty: _qty);
      if (!mounted) return;
      if (buy) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen()));
      } else {
        snack(context, 'Cart-ka ayaa lagu daray 🛒', ok: true);
      }
    } catch (e) {
      if (mounted) snack(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Product?>(
      stream: _s,
      initialData: widget.initial,
      builder: (context, snap) {
        final p = snap.data;
        if (p == null) {
          return Scaffold(
            appBar: AppBar(),
            body: snap.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator(color: LC.burgundy))
                : const EmptyState(icon: Icons.inventory_2_outlined, title: 'Alaabtan lama helin'),
          );
        }
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(actions: [WishButton(p, size: 22), const CartIconButton()]),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              // ── images ──
              AspectRatio(
                aspectRatio: 1.05,
                child: Stack(
                  children: [
                    PageView.builder(
                      itemCount: p.images.isEmpty ? 1 : p.images.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (_, i) {
                        final img = NetImg(p.images.isEmpty ? '' : p.images[i], radius: 20);
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: i == 0 ? Hero(tag: widget.heroTag ?? 'p_${p.id}', child: img) : img,
                        );
                      },
                    ),
                    if (p.images.length > 1)
                      Positioned(
                        bottom: 12,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            p.images.length,
                            (i) => AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: _page == i ? 18 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: _page == i ? LC.orange : Colors.white,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (p.hasDiscount)
                      Positioned(
                        left: 28,
                        top: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: LC.orange, borderRadius: BorderRadius.circular(10)),
                          child: Text('-${p.discountPct}% OFF',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                        ),
                      ),
                  ],
                ),
              ),
              FadeSlideIn(
                index: 2,
                child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [categoryById(p.category).name, if (p.subCategory.isNotEmpty) p.subCategory].join('  •  '),
                      style: const TextStyle(color: LC.orange, fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                    const SizedBox(height: 6),
                    Text(p.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, height: 1.2)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: PriceLine(p, size: 24)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: (p.isAvailable ? LC.green : LC.red).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(p.isAvailable ? 'In stock' : 'Out of stock',
                              style: TextStyle(
                                  color: p.isAvailable ? LC.green : LC.red, fontWeight: FontWeight.w800, fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _storeTile(p),
                    const SizedBox(height: 18),
                    if (p.description.isNotEmpty) ...[
                      const Text('Description', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                      const SizedBox(height: 6),
                      Text(p.description, style: const TextStyle(color: Color(0xFF444448), height: 1.5)),
                      const SizedBox(height: 18),
                    ],
                    const Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _Perk(Icons.verified_user_outlined, 'Safe & Secure'),
                        _Perk(Icons.workspace_premium_outlined, 'Best Quality'),
                        _Perk(Icons.local_shipping_outlined, 'Fast Delivery'),
                        _Perk(Icons.support_agent_rounded, '24/7 Support'),
                      ],
                    ),
                  ],
                ),
              ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: LC.line)),
              ),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: LC.line)),
                    child: Row(children: [
                      IconButton(
                          onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                          icon: const Icon(Icons.remove_rounded)),
                      Text('$_qty', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                      IconButton(onPressed: () => setState(() => _qty++), icon: const Icon(Icons.add_rounded)),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: (!p.isAvailable || _busy) ? null : () => _add(p),
                      child: const FittedBox(child: Text('Add to Cart')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: LC.orange),
                      onPressed: (!p.isAvailable || _busy) ? null : () => _add(p, buy: true),
                      child: const FittedBox(child: Text('Buy Now')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _storeTile(Product p) => StreamBuilder<Map<String, dynamic>>(
        stream: MerchantService.stream(p.merchantId),
        builder: (context, s) {
          final m = s.data ?? const {};
          final closed = m['isClosed'] == true;
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoreScreen(merchantId: p.merchantId))),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: LC.bg, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  ClipOval(child: NetImg(toStr(m['image']), width: 44, height: 44, placeholder: Icons.storefront_rounded)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(toStr(m['name']).isEmpty ? p.merchantName : toStr(m['name']),
                            style: const TextStyle(fontWeight: FontWeight.w900)),
                        Text(closed ? 'Closed now' : 'Open • Visit store',
                            style: TextStyle(color: closed ? LC.red : LC.green, fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          );
        },
      );
}

class _Perk extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Perk(this.icon, this.label);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: LC.line)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: LC.burgundy),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}

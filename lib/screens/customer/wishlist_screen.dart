import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/product.dart';
import '../../services/auth_service.dart';
import '../../services/cart_service.dart';
import '../../widgets/common.dart';
import 'product_detail_screen.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wishlist'), actions: const [CartIconButton()]),
      body: StreamBuilder(
        stream: Stream.value(AuthService.isLoggedIn),
        builder: (context, _) {
          if (!AuthService.isLoggedIn) {
            return EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'Wishlist-kaaga',
              subtitle: 'Gal si aad u kaydiso alaabta aad jeceshahay.',
              action: SizedBox(
                width: 180,
                child: ElevatedButton(onPressed: () => requireLogin(context), child: const Text('Login')),
              ),
            );
          }
          return StreamBuilder<List<Map<String, dynamic>>>(
            stream: CartService.wishItems(),
            builder: (context, s) {
              if (!s.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
              final items = s.data!;
              if (items.isEmpty) {
                return const EmptyState(
                    icon: Icons.favorite_border_rounded,
                    title: 'Wishlist-ku waa madhan yahay',
                    subtitle: 'Taabo ♡ alaab kasta si aad halkan ugu keydiso.');
              }
              final products = items.map((m) => Product.fromMap(toStr(m['productId']), m)).toList();
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                itemCount: products.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final p = products[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id))),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: LC.line)),
                      child: Row(
                        children: [
                          NetImg(p.image, width: 76, height: 76, radius: 12),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                PriceLine(p),
                                Text(p.merchantName, style: const TextStyle(color: LC.muted, fontSize: 12)),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              IconButton(
                                onPressed: () => CartService.toggleWish(p, false),
                                icon: const Icon(Icons.favorite_rounded, color: LC.burgundy),
                              ),
                              IconButton(
                                onPressed: () async {
                                  await CartService.add(p);
                                  if (context.mounted) snack(context, 'Cart-ka ayaa lagu daray 🛒', ok: true);
                                },
                                icon: const Icon(Icons.add_shopping_cart_rounded, color: LC.orange),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/product.dart';
import '../screens/auth/login_screen.dart';
import '../screens/customer/cart_screen.dart';
import '../screens/customer/product_detail_screen.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';

/// Haddii aan la gelin → Login. true = galay
Future<bool> requireLogin(BuildContext context) async {
  if (AuthService.isLoggedIn) return true;
  await Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen(popOnSuccess: true)));
  return AuthService.isLoggedIn;
}

class NetImg extends StatelessWidget {
  final String url;
  final double? width, height;
  final double radius;
  final BoxFit fit;
  final IconData placeholder;
  const NetImg(this.url,
      {super.key, this.width, this.height, this.radius = 0, this.fit = BoxFit.cover, this.placeholder = Icons.image_outlined});

  @override
  Widget build(BuildContext context) {
    final ph = Container(
      width: width,
      height: height,
      color: const Color(0xFFF1F1F3),
      child: Icon(placeholder, color: LC.muted.withValues(alpha: 0.6)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.isEmpty
          ? ph
          : Image.network(
              url,
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (_, __, ___) => ph,
              loadingBuilder: (c, child, p) => p == null ? child : ph,
            ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onViewAll;
  final Widget? trailing;
  const SectionHeader(this.title, {super.key, this.onViewAll, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 12, 10),
        child: Row(
          children: [
            Expanded(
              child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: LC.black)),
            ),
            if (trailing != null) trailing!,
            if (onViewAll != null)
              TextButton(
                onPressed: onViewAll,
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('View All', style: TextStyle(color: LC.black, fontWeight: FontWeight.w600)),
                  Icon(Icons.chevron_right_rounded, color: LC.black, size: 20),
                ]),
              ),
          ],
        ),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle, this.action});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(color: LC.burgundySoft, shape: BoxShape.circle),
              child: Icon(icon, size: 44, color: LC.burgundy),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: LC.black)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, textAlign: TextAlign.center, style: const TextStyle(color: LC.muted)),
            ],
            if (action != null) ...[const SizedBox(height: 18), action!],
          ]),
        ),
      );
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Text(statusLabel(status), style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 12)),
    );
  }
}

/// Flash deals — saacadda ilaa saqda dhexe
class Countdown extends StatefulWidget {
  const Countdown({super.key});
  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = DateTime.now();
    final d = DateTime(n.year, n.month, n.day + 1).difference(n);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LC.orange),
      ),
      child: Text(
        '${two(d.inHours)} : ${two(d.inMinutes % 60)} : ${two(d.inSeconds % 60)}',
        style: const TextStyle(color: LC.orange, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()]),
      ),
    );
  }
}

class CartIconButton extends StatelessWidget {
  final Color color;
  const CartIconButton({super.key, this.color = LC.black});

  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
        stream: CartService.count(),
        builder: (context, s) {
          final n = s.data ?? 0;
          return IconButton(
            onPressed: () async {
              if (!await requireLogin(context)) return;
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen()));
            },
            icon: Badge(
              isLabelVisible: n > 0,
              backgroundColor: LC.orange,
              label: Text('$n'),
              child: Icon(Icons.shopping_cart_outlined, color: color, size: 26),
            ),
          );
        },
      );
}

class PriceLine extends StatelessWidget {
  final Product p;
  final double size;
  const PriceLine(this.p, {super.key, this.size = 15});

  @override
  Widget build(BuildContext context) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          Text(money(p.price), style: TextStyle(fontSize: size, fontWeight: FontWeight.w900, color: LC.black)),
          if (p.hasDiscount)
            Text(money(p.oldPrice!),
                style: TextStyle(
                    fontSize: size * 0.78, color: LC.muted, decoration: TextDecoration.lineThrough)),
        ],
      );
}

class ProductCard extends StatelessWidget {
  final Product p;
  final double? width;
  const ProductCard(this.p, {super.key, this.width});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id, initial: p))),
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: LC.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: NetImg(p.image, radius: 12),
                  ),
                  if (p.hasDiscount)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(color: LC.orange, borderRadius: BorderRadius.circular(8)),
                        child: Text('-${p.discountPct}%',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11)),
                      ),
                    ),
                  Positioned(right: 6, top: 6, child: WishButton(p)),
                  if (!p.isAvailable)
                    Positioned.fill(
                      child: Container(
                        margin: const EdgeInsets.all(6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(12)),
                        child: const Text('Out of stock',
                            style: TextStyle(color: LC.red, fontWeight: FontWeight.w900)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.25)),
                  const SizedBox(height: 4),
                  PriceLine(p, size: 14.5),
                  if (p.merchantName.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(p.merchantName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: LC.muted, fontSize: 11.5)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WishButton extends StatelessWidget {
  final Product p;
  final double size;
  const WishButton(this.p, {super.key, this.size = 18});

  @override
  Widget build(BuildContext context) => StreamBuilder<Set<String>>(
        stream: CartService.wishIds(),
        builder: (context, s) {
          final on = s.data?.contains(p.id) ?? false;
          return InkWell(
            customBorder: const CircleBorder(),
            onTap: () async {
              if (!await requireLogin(context)) return;
              await CartService.toggleWish(p, !on);
            },
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  size: size, color: on ? LC.burgundy : LC.black),
            ),
          );
        },
      );
}

const productGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 220,
  mainAxisSpacing: 12,
  crossAxisSpacing: 12,
  childAspectRatio: 0.62,
);

class ProductGrid extends StatelessWidget {
  final List<Product> products;
  final EdgeInsets padding;
  const ProductGrid(this.products, {super.key, this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 24)});

  @override
  Widget build(BuildContext context) => GridView.builder(
        padding: padding,
        gridDelegate: productGridDelegate,
        itemCount: products.length,
        itemBuilder: (_, i) => ProductCard(products[i]),
      );
}

/// Kaar cad oo xuduud leh (Account / Dashboard)
class WhiteCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  const WhiteCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 6)});

  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 14, offset: Offset(0, 4))],
        ),
        child: child,
      );
}

class MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color color;
  final Widget? trailing;
  const MenuTile(this.icon, this.title, this.onTap, {super.key, this.color = LC.black, this.trailing});

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        leading: Icon(icon, color: color),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
        trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: LC.muted),
      );
}

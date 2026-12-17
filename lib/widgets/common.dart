import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import 'brand.dart';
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
  final bool bordered;
  const Countdown({super.key, this.bordered = true});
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
    final txt = Text(
      '${two(d.inHours)} : ${two(d.inMinutes % 60)} : ${two(d.inSeconds % 60)}',
      style: const TextStyle(color: LC.orange, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()]),
    );
    if (!widget.bordered) return txt;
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
              label: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: Text('$n', key: ValueKey(n)),
              ),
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
  final int index;
  const ProductCard(this.p, {super.key, this.width, this.index = 0});

  @override
  Widget build(BuildContext context) {
    final tag = 'p_${p.id}';
    return FadeSlideIn(
      index: index,
      child: Pressable(
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id, initial: p, heroTag: tag))),
        child: Container(
          width: width,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 14, offset: Offset(0, 5))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      margin: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFF5F7), Color(0xFFFFFFFF)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: Hero(tag: tag, child: NetImg(p.image, radius: 14, fit: BoxFit.contain)),
                    ),
                    if (p.hasDiscount) Positioned(left: 10, top: 10, child: DiscountBadge(p.discountPct)),
                    Positioned(right: 8, top: 8, child: WishButton(p)),
                    if (!p.isAvailable)
                      Positioned.fill(
                        child: Container(
                          margin: const EdgeInsets.all(6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(14)),
                          child: const Text('Out of stock', style: TextStyle(color: LC.red, fontWeight: FontWeight.w900)),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 2, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 2),
                    Row(children: [
                      Flexible(
                        child: Text(money(p.price),
                            maxLines: 1,
                            style: const TextStyle(color: LC.burgundy, fontWeight: FontWeight.w900, fontSize: 16)),
                      ),
                      if (p.hasDiscount) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(money(p.oldPrice!),
                              maxLines: 1,
                              style: const TextStyle(
                                  color: LC.muted, fontSize: 11.5, decoration: TextDecoration.lineThrough)),
                        ),
                      ],
                    ]),
                    if (p.merchantName.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(children: [
                          const Icon(Icons.storefront_outlined, size: 14, color: LC.burgundy),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(p.merchantName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: LC.muted, fontSize: 12)),
                          ),
                        ]),
                      ),
                    const SizedBox(height: 4),
                    Row(children: [
                      Expanded(child: RatingLine(p)),
                      CartAddButton(p, color: LC.orange),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// -14% — calaamad burgundy ah
class DiscountBadge extends StatelessWidget {
  final int pct;
  final double size;
  const DiscountBadge(this.pct, {super.key, this.size = 11.5});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: LC.burgundy, borderRadius: BorderRadius.circular(10)),
        child: Text('-$pct%', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: size)),
      );
}

/// ★ 4.8 (1.2k) — haddii qiimeyn jirto; haddii kale "New"
class RatingLine extends StatelessWidget {
  final Product p;
  const RatingLine(this.p, {super.key});

  static String _k(int n) => n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n';

  @override
  Widget build(BuildContext context) {
    final r = toNum(p.raw['rating']);
    final c = toNum(p.raw['ratingCount']).toInt();
    if (r <= 0) {
      return Row(children: [
        const Icon(Icons.local_fire_department_rounded, size: 15, color: LC.orange),
        const SizedBox(width: 2),
        Text(p.sold > 0 ? '${_k(p.sold)} sold' : 'New',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: LC.muted)),
      ]);
    }
    return Row(children: [
      const Icon(Icons.star_rounded, size: 16, color: LC.orange),
      const SizedBox(width: 2),
      Text(r.toStringAsFixed(1), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
      if (c > 0) Text(' (${_k(c)})', style: const TextStyle(fontSize: 12, color: LC.muted)),
    ]);
  }
}

/// 🛒 batoon yar — cart-ka ku dar
class CartAddButton extends StatefulWidget {
  final Product p;
  final Color color;
  final double size;
  const CartAddButton(this.p, {super.key, this.color = LC.burgundy, this.size = 34});

  @override
  State<CartAddButton> createState() => _CartAddButtonState();
}

class _CartAddButtonState extends State<CartAddButton> {
  bool _done = false;

  Future<void> _add() async {
    if (!widget.p.isAvailable) return snack(context, 'Out of stock');
    if (!await requireLogin(context)) return;
    await CartService.add(widget.p);
    if (!mounted) return;
    setState(() => _done = true);
    snack(context, 'Cart-ka ayaa lagu daray 🛒', ok: true);
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _done = false);
    });
  }

  @override
  Widget build(BuildContext context) => Pressable(
        scale: 0.85,
        onTap: _add,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: widget.size + 4,
          height: widget.size,
          decoration: BoxDecoration(
            color: _done ? LC.green : widget.color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(_done ? Icons.check_rounded : Icons.add_shopping_cart_rounded,
                key: ValueKey(_done), color: Colors.white, size: widget.size * 0.55),
          ),
        ),
      );
}

/// Logo-ga header-ka: bacda + LOLNYOL + tagline
class LolHeaderLogo extends StatelessWidget {
  final double height;
  const LolHeaderLogo({super.key, this.height = 42});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/images/bag.png', height: height, errorBuilder: (_, __, ___) => const SizedBox()),
          const SizedBox(width: 4),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LolWordmark(size: height * 0.52),
              LolTagline(size: height * 0.16),
            ],
          ),
        ],
      );
}

/// Free Delivery · Secure Payment · 24/7 Support
class TrustStrip extends StatelessWidget {
  final EdgeInsets margin;
  const TrustStrip({super.key, this.margin = const EdgeInsets.fromLTRB(16, 14, 16, 4)});

  @override
  Widget build(BuildContext context) {
    Widget item(IconData i, String a, String b) => Expanded(
          child: Row(children: [
            Icon(i, color: LC.burgundy, size: 26),
            const SizedBox(width: 6),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FittedBox(fit: BoxFit.scaleDown, child: Text(a, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                FittedBox(fit: BoxFit.scaleDown, child: Text(b, style: const TextStyle(color: LC.muted, fontSize: 10.5))),
              ]),
            ),
          ]),
        );
    return Container(
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: LC.line),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Row(children: [
        item(Icons.local_shipping_outlined, 'Free Delivery', 'Orders over \$50'),
        Container(width: 1, height: 30, color: LC.line, margin: const EdgeInsets.symmetric(horizontal: 6)),
        item(Icons.verified_user_outlined, 'Secure Payment', '100% Protected'),
        Container(width: 1, height: 30, color: LC.line, margin: const EdgeInsets.symmetric(horizontal: 6)),
        item(Icons.support_agent_rounded, '24/7 Support', 'Always Available'),
      ]),
    );
  }
}

/// 03 : 23 : 32 — Saac · Daqiiqo · Ilbiriqsi
class CountdownBoxes extends StatefulWidget {
  const CountdownBoxes({super.key});
  @override
  State<CountdownBoxes> createState() => _CountdownBoxesState();
}

class _CountdownBoxesState extends State<CountdownBoxes> {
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
    Widget box(int v, String l) => Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 50,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(color: LC.orange, borderRadius: BorderRadius.circular(10)),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (c, a) => SlideTransition(
                  position: Tween(begin: const Offset(0, -0.5), end: Offset.zero).animate(a),
                  child: FadeTransition(opacity: a, child: c)),
              child: Text(two(v),
                  key: ValueKey(v),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(height: 3),
          Text(l, style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
        ]);
    const colon = Padding(
      padding: EdgeInsets.fromLTRB(4, 0, 4, 16),
      child: Text(':', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 12, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white38),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Padding(
          padding: EdgeInsets.only(right: 8, bottom: 14),
          child: Icon(Icons.access_time_rounded, color: Colors.white, size: 22),
        ),
        box(d.inHours, 'Saac'),
        colon,
        box(d.inMinutes % 60, 'Daqiiqo'),
        colon,
        box(d.inSeconds % 60, 'Ilbiriqsi'),
      ]),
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
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                transitionBuilder: (c, a) => ScaleTransition(
                    scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: c),
                child: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    key: ValueKey(on), size: size, color: on ? LC.burgundy : LC.black),
              ),
            ),
          );
        },
      );
}

const productGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 220,
  mainAxisSpacing: 12,
  crossAxisSpacing: 12,
  childAspectRatio: 0.57,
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
        itemBuilder: (_, i) => ProductCard(products[i], index: i),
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

// ════════════════════════════════════════════════════════════
//  ANIMATIONS — LOLNYOL
// ════════════════════════════════════════════════════════════

/// Fade + slide + scale marka uu soo muuqdo (stagger: index)
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  final Offset from;
  final Duration duration;
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.from = const Offset(0, 0.12),
    this.duration = const Duration(milliseconds: 480),
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  Timer? _t;

  @override
  void initState() {
    super.initState();
    final delay = 55 * (widget.index % 10);
    if (delay == 0) {
      _c.forward();
    } else {
      _t = Timer(Duration(milliseconds: delay), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _a,
        child: SlideTransition(
          position: Tween<Offset>(begin: widget.from, end: Offset.zero).animate(_a),
          child: ScaleTransition(scale: Tween<double>(begin: 0.95, end: 1).animate(_a), child: widget.child),
        ),
      );
}

/// Marka la taabto wuu yara yaraadaa (press effect)
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.95});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// Garaacid (pulse) joogto ah — badges, ⚡
class Pulse extends StatefulWidget {
  final Widget child;
  final double min, max;
  final Duration duration;
  const Pulse({super.key, required this.child, this.min = 0.92, this.max = 1.06, this.duration = const Duration(milliseconds: 900)});

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration)..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
        scale: Tween<double>(begin: widget.min, end: widget.max)
            .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
        child: widget.child,
      );
}

/// Kor-hoos u dabaal (floating) — banner icon
class Floating extends StatefulWidget {
  final Widget child;
  final double dy;
  const Floating({super.key, required this.child, this.dy = 10});

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, -widget.dy * Curves.easeInOut.transform(_c.value)),
          child: child,
        ),
        child: widget.child,
      );
}

/// ⚡ FLASH DEAL — kaar yar (3 shaashadda)
class FlashDealCard extends StatelessWidget {
  final Product p;
  final int index;
  final double width;
  const FlashDealCard(this.p, {super.key, this.index = 0, this.width = 132});

  @override
  Widget build(BuildContext context) {
    final tag = 'flash_${p.id}';
    return FadeSlideIn(
      index: index,
      from: const Offset(0.35, 0),
      child: Pressable(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id, initial: p, heroTag: tag))),
        child: Container(
          width: width,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 12, offset: Offset(0, 4))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(children: [
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Hero(
                    tag: tag,
                    child: NetImg(p.image, width: width - 12, height: width - 26, radius: 12, fit: BoxFit.contain),
                  ),
                ),
                if (p.hasDiscount) Positioned(left: 8, top: 8, child: Pulse(child: DiscountBadge(p.discountPct, size: 10.5))),
                Positioned(right: 6, top: 6, child: WishButton(p, size: 15)),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 6, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                    Text(money(p.price),
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: LC.burgundy)),
                    if (p.hasDiscount)
                      Text(money(p.oldPrice!),
                          style: const TextStyle(fontSize: 10.5, color: LC.muted, decoration: TextDecoration.lineThrough)),
                    const SizedBox(height: 4),
                    Row(children: [
                      Expanded(child: RatingLine(p)),
                      CartAddButton(p, size: 28),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

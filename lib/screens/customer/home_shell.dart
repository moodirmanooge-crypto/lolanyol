import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'account_screen.dart';
import 'categories_screen.dart';
import 'deals_screen.dart';
import 'home_screen.dart';
import 'wishlist_screen.dart';

/// Bottom nav: Home · Categories · Deals · Wishlist · Account
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static void goTab(BuildContext context, int i) =>
      context.findAncestorStateOfType<_HomeShellState>()?.setTab(i);

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _i = 0;
  void setTab(int i) => setState(() => _i = i);

  Widget _tab(int i, IconData icon, IconData active, String label, {bool dot = false}) {
    final on = _i == i;
    return Expanded(
      flex: on ? 13 : 10,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setTab(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          height: 58,
          decoration: BoxDecoration(
            color: on ? LC.burgundy : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
            boxShadow: on ? [BoxShadow(color: LC.burgundy.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))] : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(clipBehavior: Clip.none, children: [
                AnimatedScale(
                  scale: on ? 1.12 : 1,
                  duration: const Duration(milliseconds: 300),
                  child: Icon(on ? active : icon, color: on ? Colors.white : LC.black, size: 24),
                ),
                if (dot && !on)
                  Positioned(
                    right: -3,
                    top: -2,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(color: LC.orange, shape: BoxShape.circle),
                    ),
                  ),
              ]),
              const SizedBox(height: 2),
              FittedBox(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 11.5, fontWeight: on ? FontWeight.w800 : FontWeight.w600, color: on ? Colors.white : LC.black)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _i,
        children: const [
          HomeScreen(),
          CategoriesScreen(),
          DealsScreen(),
          WishlistScreen(),
          AccountScreen(),
        ],
      ),
      extendBody: true,
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(34),
            boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 20, offset: Offset(0, 6))],
          ),
          child: Row(
            children: [
              _tab(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
              _tab(1, Icons.grid_view_outlined, Icons.grid_view_rounded, 'Categories'),
              _tab(2, Icons.local_offer_outlined, Icons.local_offer_rounded, 'Deals', dot: true),
              _tab(3, Icons.favorite_border_rounded, Icons.favorite_rounded, 'Wishlist'),
              _tab(4, Icons.person_outline_rounded, Icons.person_rounded, 'Account'),
            ],
          ),
        ),
      ),
    );
  }
}

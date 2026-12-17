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
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: LC.line)),
        ),
        child: BottomNavigationBar(
          currentIndex: _i,
          onTap: setTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedItemColor: LC.orange,
          unselectedItemColor: LC.black,
          selectedFontSize: 11.5,
          unselectedFontSize: 11.5,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home_rounded), label: 'Home'),
            BottomNavigationBarItem(
                icon: Icon(Icons.grid_view_outlined), activeIcon: Icon(Icons.grid_view_rounded), label: 'Categories'),
            BottomNavigationBarItem(
                icon: Icon(Icons.local_offer_outlined), activeIcon: Icon(Icons.local_offer_rounded), label: 'Deals'),
            BottomNavigationBarItem(
                icon: Icon(Icons.favorite_border_rounded), activeIcon: Icon(Icons.favorite_rounded), label: 'Wishlist'),
            BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded), activeIcon: Icon(Icons.person_rounded), label: 'Account'),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

/// Qaybaha waaweyn ee LOLNYOL (Global Marketplace & Technology Company)
class LolCategory {
  final String id;
  final String name;
  final String so; // Af-Soomaali
  final IconData icon;
  final List<String> subs; // talooyin subcategory (merchant-ku hal taabasho)
  const LolCategory(this.id, this.name, this.so, this.icon, this.subs);
}

const List<LolCategory> lolCategories = [
  LolCategory('fashion', 'Fashion', 'Dharka & Moodada', Icons.checkroom_rounded,
      ['Women', 'Men', 'Kids', 'Shoes', 'Bags', 'Hijab & Cabaayad', 'Watches', 'Accessories']),
  LolCategory('beauty', 'Beauty', 'Qurxinta & Daryeelka', Icons.face_retouching_natural_rounded,
      ['Skincare', 'Makeup', 'Perfume', 'Hair Care', 'Unsi & Cuud', 'Personal Care']),
  LolCategory('electronics', 'Electronics', 'Elektaroonig', Icons.phone_iphone_rounded,
      ['Smart Phones', 'Laptops', 'Smart Watch', 'Audio & AirPods', 'Chargers', 'TV', 'Printers', 'Accessories']),
  LolCategory('home', 'Home & Living', 'Guriga & Qalabka', Icons.chair_rounded,
      ['Furniture', 'Kitchen', 'Bedding', 'Decor', 'Lighting', 'Cleaning']),
  LolCategory('grocery', 'Grocery', 'Raashin & Cabitaan', Icons.shopping_basket_rounded,
      ['Rice', 'Sugar', 'Flour', 'Oil', 'Pasta', 'Spices', 'Water & Juice', 'Milk', 'Snacks']),
  LolCategory('motors', 'Motors & Vehicles', 'Gaariga & Gaadiidka', Icons.directions_car_rounded,
      ['Cars', 'Motorcycles', 'Bajaj', 'Spare Parts', 'Tyres', 'Oils & Care']),
  LolCategory('food', 'Food Delivery', 'Cunto & Cabitaanno', Icons.restaurant_rounded,
      ['Foods', 'Pizza', 'Burger & Shawarma', 'Hot Drinks', 'Cold Drinks', 'Desserts']),
  LolCategory('logistics', 'Logistics & Delivery', 'Gaarsiinta Alaabta', Icons.local_shipping_rounded,
      ['Same-day Delivery', 'Parcels', 'Moving', 'Cargo', 'International']),
  LolCategory('payments', 'Digital Payments', 'Lacag-bixinta Digital', Icons.account_balance_wallet_rounded,
      ['Mobile Money', 'Airtime', 'Bills', 'Gift Cards', 'Exchange']),
];

LolCategory categoryById(String? id) {
  final k = (id ?? '').toLowerCase().trim();
  return lolCategories.firstWhere(
    (c) => c.id == k || c.name.toLowerCase() == k,
    orElse: () => lolCategories.first,
  );
}

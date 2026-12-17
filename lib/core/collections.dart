// ════════════════════════════════════════════════════════════
//  LOLNYOL — magacyada database-ka (Firestore + Storage)
//  Wax kasta oo la kaydiyo wuxuu ku bilaabmaa  lolnyol_
// ════════════════════════════════════════════════════════════
class Col {
  Col._();
  static const users = 'lolnyol_users';
  static const merchants = 'lolnyol_merchants';
  static const subcategories = 'lolnyol_subcategories'; // lolnyol_merchants/{id}/lolnyol_subcategories
  static const products = 'lolnyol_products';
  static const orders = 'lolnyol_orders';
  static const carts = 'lolnyol_carts'; // lolnyol_carts/{uid}/lolnyol_cart_items
  static const cartItems = 'lolnyol_cart_items';
  static const wishlists = 'lolnyol_wishlists'; // lolnyol_wishlists/{uid}/lolnyol_wishlist_items
  static const wishlistItems = 'lolnyol_wishlist_items';
  static const withdrawals = 'lolnyol_withdraw_requests';
  static const notifications = 'lolnyol_notifications';
  static const banners = 'lolnyol_banners';
  static const reviews = 'lolnyol_reviews';
}

class StorageDir {
  StorageDir._();
  static const products = 'lolnyol_product_images';
  static const merchants = 'lolnyol_merchant_images';
  static const banners = 'lolnyol_banner_images';
  static const users = 'lolnyol_user_images';
}

class AppConfig {
  AppConfig._();
  static const appName = 'LOLNYOL';
  static const tagline = 'EVERYTHING IN ONE PLACE.';
  static const currency = '\$';
  static const deliveryFee = 1.0; // $ dalab kasta (ganacsade kasta)
  static const defaultCommission = 10.0; // %
  static const merchantEmailDomain = 'merchant.lolnyol.app';
  /// ✅ Email-yadan si toos ah ayay ADMIN u noqdaan (login / sign up)
  ///    Ku dar email kale haddii aad rabto admin dheeraad ah (yaryar ku qor).
  static const adminEmails = <String>[
    'moodirmanooge@gmail.com',
  ];
  static bool isAdminEmail(String? e) => adminEmails.contains((e ?? '').trim().toLowerCase());

  static const webUrl = 'https://lolnyol-app.web.app';
  static const privacyUrl = 'https://lolnyol-app.web.app/privacy';
  static const termsUrl = 'https://lolnyol-app.web.app/terms';
  static const supportUrl = 'https://lolnyol-app.web.app/support';
  static const deleteAccountUrl = 'https://lolnyol-app.web.app/privacy#delete-account';
  // ⚠️ Hubi lambarka support-ka (WhatsApp + call)
  static const supportPhone = '+252617753787';
  static const supportWhatsApp = '252617753787';
  static const supportEmail = 'moodirmanooge@gmail.com';
  static const paymentMethods = [
    'Cash on Delivery',
    'EVC Plus',
    'Zaad',
    'eDahab',
    'Sahal',
    'Premier Wallet',
  ];
}

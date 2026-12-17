# LOLNYOL — Everything in one place.

**LOLNYOL — Global Marketplace & Technology Company**
Flutter app (Android + iOS) · Firebase (Auth, Firestore, Storage)
Midabada: Burgundy `#800020` · White `#FFFFFF` · Black `#111111` · Orange `#FF6A00`

---

## 1. Qaybaha (Categories)

Fashion · Beauty · Electronics · Home & Living · Grocery · Motors & Vehicles ·
Food Delivery · Logistics & Delivery · Digital Payments
(`lib/core/categories.dart` — qayb kasta waxay leedahay subcategory talooyin)

## 2. Saddexda dhinac ee app-ka

| Qofka | Sida uu u galo | Waxa uu helo |
|---|---|---|
| **Customer** | Email + password (Sign up) — ama guest ahaan u daawo | Home, Categories, Deals, Wishlist, Account, Cart, Checkout, My Orders |
| **Merchant (ganacsade)** | **Merchant Code + Password** (Seller Center) — admin-ka ayaa bixiya | Dashboard, Wallet, Add Product, My Products, Orders, Subcategories, Withdraw, Store Profile, Open/Close |
| **Admin** | Email + password, `role: "admin"` | Overview, Merchants (register / approve / suspend), Orders, Payouts, Banners |

App-ku si toos ah ayuu u furaa dashboard-ka saxda ah (`lib/screens/root_gate.dart`)
oo session-ku wuu sii jiraa ilaa Logout.

## 3. Database — wax kasta waa `lolnyol_`

| Collection | Waxa ku jira |
|---|---|
| `lolnyol_users/{uid}` | name, email, phone, address, city, **role** (customer/merchant/admin), merchantId |
| `lolnyol_merchants/{CODE}` | code, name, ownerName, merchantPhone, email, customerlocation, category, sub_category, type, commission, wallet, totalSales, totalWithdrawn, commissionEarned, isClosed, openingTime, status, approved, image, deliveryTime, uid, loginEmail |
| `lolnyol_merchants/{CODE}/lolnyol_subcategories` | name, order (merchant-ku wuu kala hormariyaa) |
| `lolnyol_products` | name, price, oldPrice, images, merchantId, merchantName, category, subCategory, isAvailable, isFlashDeal, stock |
| `lolnyol_orders` | orderCode, customer…, merchantId, items[], subtotal, deliveryFee, total, status, paymentMethod |
| `lolnyol_carts/{uid}/lolnyol_cart_items` | cart-ka customer-ka |
| `lolnyol_wishlists/{uid}/lolnyol_wishlist_items` | wishlist |
| `lolnyol_withdraw_requests` | merchantId, amount, method, phone, status |
| `lolnyol_notifications` | toUserId / toMerchantId, title, body, read |
| `lolnyol_banners` | sawirrada bogga hore |
| `lolnyol_reviews` | (diyaar mustaqbalka) |

Storage: `lolnyol_product_images/`, `lolnyol_merchant_images/`, `lolnyol_banner_images/`, `lolnyol_user_images/`

## 4. Dejinta (Setup) — tallaabo tallaabo

```bash
# 1) Flutter (3.27+) — Android/iOS folders samee (lib/ lama taabanayo)
cd lolnyol
flutter create . --org com.lolnyol --project-name lolnyol --platforms android,ios
flutter pub get

# 2) Firebase project CUSUB samee: console.firebase.google.com → "lolnyol"
#    Daar: Authentication (Email/Password) · Firestore · Storage
dart pub global activate flutterfire_cli
flutterfire configure --project=<lolnyol-project-id>
#    → wuxuu qorayaa lib/firebase_options.dart + google-services.json + GoogleService-Info.plist

# 3) Rules
npm i -g firebase-tools
firebase login
firebase use <lolnyol-project-id>
firebase deploy --only firestore:rules,storage

# 4) App icon (Android + iOS)
dart run flutter_launcher_icons

# 5) Orod
flutter run
```

### Android
`android/app/build.gradle(.kts)` → `minSdk = 23` (Firebase Auth ayaa u baahan).
Package name: `com.lolnyol.lolnyol` (ama beddel `applicationId`).

### iOS — `ios/Runner/Info.plist` ku dar (image_picker):
```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>LOLNYOL needs your photos to upload product images.</string>
<key>NSCameraUsageDescription</key>
<string>LOLNYOL needs the camera to take product photos.</string>
```
`ios/Podfile` → `platform :ios, '13.0'`, kadib `cd ios && pod install`.

## 5. Admin-ka koowaad

Email-yada ku jira `AppConfig.adminEmails` (`lib/core/collections.dart`) iyo `lolAdminEmails()`
(`firestore.rules`) si toos ah ayay **admin** u noqdaan marka ay login / sign up sameeyaan.
Qof kasta oo kale → **customer**. Ganacsade (Merchant Code) → **merchant**.
`lolnyol_users` document kasta ID-giisu waa **email-ka** qofka.

## 6. Diiwaangelinta ganacsadaha (Admin → Merchants → Register)

Admin-ku wuxuu geliyaa: Merchant Code (si toos ah ayuu u sameeyaa, e.g. `A1234`),
Password, Store name, Owner, Phone, Email, Location, **Category**, Type, Commission %,
Delivery time, logo, iyo subcategories-ka bilowga ah.

Waxaa si toos ah loo abuuraa:
- Firebase Auth account: `a1234@merchant.lolnyol.app` (merchant-ku ma arko — Code-ka ayuu isticmaalaa)
- `lolnyol_merchants/A1234` (wallet 0, isClosed false, status approved …)
- `lolnyol_users/{uid}` → `role: merchant, merchantId: A1234`
- Subcategories-ka category-ga

Dialog-ga dhammaadka → **Copy all** → u dir ganacsadaha Code + Password.
Admin-ku wuxuu kaloo ka furi karaa dukaan kasta: *Open Dashboard / Add Product / Products / Orders*.

## 7. Lacagta (Wallet) & Orders

`pending → approved → shipped → delivered` (ama `cancelled`)
- **Approve** → wallet-ka merchant-ka += subtotal − commission% · LOLNYOL commission-ka wuu xisaabiyaa
- **Cancel** kadib approve → lacagta dib ayaa looga jarayaa
- **Withdraw**: merchant-ku codsi → Admin → Payouts → *Approve (Paid)* → wallet-ka waa laga jarayaa

## 8. Tallaabooyinka xiga (talo)

- **Cloud Functions**: wallet-ka iyo commission-ka u wareeji server-ka (hadda client-ka ayaa sameeya — rules-ku way xaddidayaan, laakiin server ayaa ammaan badan)
- **Push notifications (FCM)** dalab cusub / payout
- EVC Plus / Zaad / eDahab payment API
- Reviews & ratings · Driver app (Logistics)

---
`lib/` structure:
```
core/        theme, collections (lolnyol_*), categories, utils
models/      product, order
services/    auth, product, cart(+wishlist), order, merchant(+withdraw, notifications), subcategory
widgets/     brand (logo), common, order_card
screens/
  auth/      login, register, merchant_login
  customer/  home_shell, home, categories, search, deals, wishlist, product_detail, store, cart(+checkout), orders, account
  merchant/  dashboard, add_product, products, orders, subcategories, withdraw, store_profile
  admin/     dashboard, merchants(+detail), register_merchant, withdrawals, banners
```

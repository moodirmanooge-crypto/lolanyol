# LOLNYOL — Release Guide (Play Store + App Store)

Package / Bundle ID (rasmi, mar walba isku mid): **`com.lolnyol.app`**
Version: `pubspec.yaml` → `version: 1.0.0+1`  (`1.0.0` = versionName · `+1` = versionCode)
> Upload kasta oo cusub → kordhi `+1` → `+2`, `+3` …

---

## A. Android file-yada (ku beddel)

| File (zip-ka) | Meesha project-kaaga |
|---|---|
| `android/app/build.gradle.kts` | `android\app\build.gradle.kts` |
| `android/app/src/main/AndroidManifest.xml` | `android\app\src\main\AndroidManifest.xml` |
| `android/app/src/main/kotlin/com/lolnyol/app/MainActivity.kt` | isla meeshaas (folder cusub) |

⚠️ **Tirtir** folder-ka hore: `android\app\src\main\kotlin\com\example\` (MainActivity-gii hore).
Haddii labo MainActivity jiraan ama package-ku khaldan yahay → app-ku wuu **crash** gareeyaa.

---

## B. Firebase — package cusub ku xir

```powershell
$env:Path += ";$env:LOCALAPPDATA\Pub\Cache\bin"
flutterfire configure --project=barakaat-a9fe1 --platforms=android,ios --android-package-name=com.lolnyol.app --ios-bundle-id=com.lolnyol.app --yes
```
Wuxuu Firebase-ka ku diiwaangelinayaa `com.lolnyol.app` (Android + iOS) oo cusboonaysiinayaa
`google-services.json`, `GoogleService-Info.plist` iyo `lib\firebase_options.dart`.

---

## C. iOS bundle id → com.lolnyol.app (Windows ka)

```powershell
(Get-Content ios\Runner.xcodeproj\project.pbxproj) -replace 'com\.example\.lolnyolApp','com.lolnyol.app' | Set-Content ios\Runner.xcodeproj\project.pbxproj
```

`ios\Runner\Info.plist` → `<dict>` gudihiisa ku dar:
```xml
<key>CFBundleDisplayName</key>
<string>LOLNYOL</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>LOLNYOL uses your photos to upload product and store images.</string>
<key>NSCameraUsageDescription</key>
<string>LOLNYOL uses the camera to take product photos.</string>
<key>ITSAppUsesNonExemptEncryption</key>
<false/>
```

---

## D. Upload Key (Android) — HAL MAR

```powershell
cd android\app
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
cd ..\..
```
- Password samee (xusuuso!). Su'aalaha: magacaaga, LOLNYOL, Mogadishu, Banadir, SO → `yes`.
- `android\key.properties.example` → koobi → magaca ka dhig **`android\key.properties`** → geli password-ka.

⚠️ **`upload-keystore.jks` + password-ka** meel ammaan ah ku kaydi (Google Drive / USB).
Haddii aad lumiso, update uma diri kartid (waa in Google Support la weydiiyo reset).

`.gitignore` ku dar:
```
android/key.properties
android/app/upload-keystore.jks
```

---

## E. Build (Android)

```powershell
dart run flutter_launcher_icons
flutter clean
flutter pub get
flutter build appbundle --release
```
Natiijada: **`build\app\outputs\bundle\release\app-release.aab`** ← kan ayaa Play Store la geliyaa.

Tijaabi release-ka telefoonka ka hor (crash ma jiro?):
```powershell
flutter build apk --release
flutter install --release
```

---

## F. Google Play Console — Closed testing

1. **play.google.com/console** → Create app
   - App name: **LOLNYOL** · Default language: English · App · Free
2. **Dashboard → Set up your app** (dhammaan buuxi):
   - **Privacy policy URL** (waajib — app-ku wuxuu ururiyaa email, phone, address)
   - **App access** → "All or some functionality is restricted" → sii login tijaabo:
     customer email + password, iyo Merchant Code + password (reviewer-ka)
   - **Ads**: No · **Content rating**: questionnaire (Shopping) · **Target audience**: 18+
   - **Data safety**: Email, Name, Phone, Address, Photos (product images), Purchase history →
     collected, encrypted in transit, users can request deletion (**Account → Delete account**)
   - **Delete account URL**: bog/email aad ku qorto sida loo tirtiro (tusaale support email)
   - **Government apps / Financial features**: No (ama sax haddii mobile money la isticmaalo)
3. **Store listing**: icon 512×512 (`assets\icon\app_icon.png` → resize), feature graphic 1024×500,
   ugu yaraan 2 screenshot telefoon, short + full description.
4. **Testing → Closed testing → Create track** → Testers: email list (Google Group ama emails)
5. **Create release** → upload `app-release.aab` → Release name `1.0.0 (1)` → **Review → Start rollout**
6. **Play App Signing** → App integrity → koobi **SHA-1** iyo **SHA-256** →
   Firebase Console → Project settings → Android `com.lolnyol.app` → **Add fingerprint** (labadaba).

> Account shakhsi ah oo cusub: Production-ka kahor waa in **12 tester** ay ku jiraan closed testing
> **14 maalmood** oo isku xigta.

---

## G. Apple App Store (waxaa loo baahan yahay Mac + Xcode)

1. **Apple Developer Program** ($99/sanad) → developer.apple.com
2. **Identifiers** → App ID: `com.lolnyol.app`
3. **App Store Connect** → My Apps → **+** → New App → LOLNYOL · Bundle ID `com.lolnyol.app` · SKU `lolnyol001`
4. Mac-ga:
   ```bash
   flutter pub get
   cd ios && pod install && cd ..
   open ios/Runner.xcworkspace
   ```
   Xcode → Runner → **Signing & Capabilities** → Team dooro · Bundle Identifier `com.lolnyol.app`
   · iOS Deployment Target **13.0** (ama ka sareeya)
5. ```bash
   flutter build ipa --release
   ```
   → Xcode **Organizer** ama **Transporter** app → upload `build/ios/ipa/*.ipa`
6. App Store Connect → **TestFlight** → Internal / External testers (closed testing-ka Apple)
7. Submit: privacy policy URL, App Privacy (data types), demo login (reviewer), screenshots
   6.7" & 6.5", **account deletion** (app-ka ayuu ku jiraa ✅)

---

## H. Hubinta ka hor upload (crash-free checklist)

- [ ] `flutter run --release` telefoon dhab ah → login, add to cart, checkout, merchant add product
- [ ] Firestore Rules (lolnyol_) waa la geliyay → `permission-denied` ma jiro
- [ ] `android:label="LOLNYOL"` · icon-ka cusub
- [ ] `version` waa la kordhiyay upload kasta
- [ ] `key.properties` + `.jks` backup

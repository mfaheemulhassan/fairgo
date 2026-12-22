# FairGo — Progress & Agent Handoff

> **Last updated:** 2026-12-20
> **Project root:** `/Users/mfaheemulhassan/Desktop/FairGo`
> **Firebase project:** `mobile-computing-b047c` (Spark free plan — NO Cloud Functions)
> **Run target:** Chrome (`flutter run -d chrome`) with automatic ~390×844 phone frame via `PhoneFrameWrapper`.

---

## Completed Milestones

### Phase 1 (Committed `d3f5202`)
- Clean architecture (`lib/core`, `lib/features/*`), Riverpod 3, `go_router`, Material 3 light/dark theme, English + Urdu RTL, `PhoneFrameWrapper`.
- Firebase configured (`mobile-computing-b047c`), `firestore.rules`, `storage.rules`, `firestore.indexes.json`.
- Splash, 3-slide Onboarding, Auth (Email/Password + Google + Demo Mode), Role Selection, Profile with avatar upload.
- Passenger Map Flow (OpenStreetMap, Nominatim, OSRM, PricingCalculator, Fare Stepper, Animated Offers, Live Tracking, Cancel Dialog).

### Phase 2 (Complete)
1. **Packages Added**: `fl_chart`, `connectivity_plus`, `lottie`, `flutter_launcher_icons`, `flutter_native_splash`.
2. **Driver App (`lib/features/driver/`)**:
   - `driver_controller.dart`: online/offline toggle, throttled location+geohash updates (12s), nearby requests filtered by radius & sorted by distance, accept/counter-offer with 60s expiry, active trip progression (`arriving -> verify PIN -> inProgress -> completed`), weekly earnings tracking.
   - `driver_onboarding_screen.dart`: vehicle details, CNIC/license/vehicle photo upload, pending verification status banner.
   - `driver_earnings_screen.dart`: Today / Week / Total cards + `fl_chart` 7-day bar chart.
   - `driver_home_screen.dart`: full live driver dashboard.
3. **Negotiation Engine (`lib/features/rides/data/ride_repository.dart`)**:
   - Atomic `acceptOffer` Firestore transaction locks ride and auto-declines all competing pending offers to eliminate race conditions.
   - `submitOffer` checks ride is still `requested`/`offered`.
   - Cost-efficient `.limit(...)` on all Firestore queries.
4. **Better-Than-inDrive Features**:
   - **Fair Price Meter** (`FairPriceEvaluator`): green/amber/red fairness indicator + countdown timer on every offer card.
   - **Safety**: 4-digit Trip PIN verification, Share Trip link copy, SOS button showing Police `15` & Rescue `1122` + logging `sosEvent`.
   - **In-App Real-Time Chat** (`lib/features/chat/presentation/ride_chat_screen.dart`) with quick-reply chips.
   - **Ratings & Reviews** (`rating_dialog.dart`): two-way stars + tags + transactional driver average rating update.
   - **Ride History & Receipts** (`ride_history_screen.dart`).
   - **Wallet Ledger & Promo Codes** (`wallet_screen.dart`, codes: `FAIR20`, `UNI50`, `WELCOME100`).
   - **Saved Places CRUD** (`saved_places_screen.dart`).
   - **FCM Notification Service** (`lib/core/services/notification_service.dart`).
   - **Offline Handling**: Firestore persistence enabled in `main.dart` + global `ConnectivityBanner`.
5. **Admin Console** (`lib/features/admin/presentation/admin_home_screen.dart`):
   - 3 tabs: Driver Approve/Reject, SOS & Rides Monitor, Pricing Config sliders.
6. **University Deliverables**:
   - `firebase.json` configured with Auth/Firestore/Storage Emulators + UI.
   - `docs/DIAGRAMS.md` (Architecture, ER, Use-Case, Negotiation Sequence in Mermaid).
   - `docs/TESTING_REPORT.md` & `docs/DEMO_SCRIPT.md`.
   - `test/fair_price_and_promo_test.dart`.

---

## Remaining Optional Enhancements (Post-Submission)

- Run `flutter_launcher_icons` & `flutter_native_splash` with a custom exported PNG icon asset.
- Add live Firestore admin security rule claims if deploying multi-admin production access.
- Deploy Firebase rules/indexes after creating the `(default)` Firestore database in the Firebase Console:
  `npx -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes,storage --project mobile-computing-b047c`
- Complete iOS `GoogleService-Info.plist` injection via Xcode/CocoaPods when building on an iOS simulator or device.

### Final Phase (Complete)
1. **Performance & Caching**:
   - Nominatim: 400 ms debounce (`destination_search_sheet.dart`), 10-min search / 15-min reverse-geocode in-memory TTL cache, max 1 req/s rate guard (`nominatim_service.dart`).
   - OSRM: 15-min in-memory TTL cache keyed by rounded coordinates (`osrm_service.dart`).
   - Driver GPS writes throttled to 5 s AND >= 20 m movement (`driver_controller.dart`).
   - `FlutterMap` wrapped in `RepaintBoundary` (`passenger_home_screen.dart`).
   - Deferred lazy loading (`deferred as`) for `admin_home_screen.dart` and `driver_earnings_screen.dart` (`app_router.dart`).
   - Measured release web build: `build/web` = **42 MB**, `main.dart.js` = **3.7 MB**, MaterialIcons reduced **98.9%** (17.9 KB), CupertinoIcons reduced **99.4%** (1.47 KB).
2. **Firebase Hosting & Web Loader**:
   - Configured `hosting` block in `firebase.json` (`public: build/web`, SPA rewrite to `/index.html`, immutable cache headers for static assets, `no-cache` for `index.html`).
   - Added lightweight animated CSS loading screen in `web/index.html` dismissed on `flutter-first-frame`.
3. **Android & iOS Readiness**:
   - Generated original green/amber icon `assets/icon/fairgo_icon.png` (512×512 PNG) and ran `flutter_launcher_icons` + `flutter_native_splash`.
   - Added Android permissions (`INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `CAMERA`, `READ_MEDIA_IMAGES`, `POST_NOTIFICATIONS`) and `android:label="FairGo"` in `android/app/src/main/AndroidManifest.xml`.
   - Added iOS usage descriptions and `CFBundleDisplayName="FairGo"` in `ios/Runner/Info.plist`.
   - Note: `flutter build apk --debug` was interrupted by a server restart while downloading Android engine artifacts; re-run locally with `flutter build apk --debug`.
4. **Demo Mode One-Window Switcher**:
   - Added `DEMO → DRIVER` chip on `passenger_home_screen.dart` and `Switch to Passenger` button on `driver_home_screen.dart`.
5. **Documentation Suite (`docs/`)**:
   - `docs/PERFORMANCE.md` (measured numbers & optimization table)
   - `docs/SCALABILITY.md` (security audit + honest scaling limits + upgrade path)
   - `docs/PLATFORM_NOTES.md` (Android & iOS readiness + exact Xcode steps)
   - `docs/VIVA_GUIDE.md` (problem statement, formulas, 25 likely viva Q&As citing exact file names)

### Final Mega Phase: Sign-Up Fix + Part A + Part B + Part C (Complete)
1. **Critical Bug Fixed (`users/{uid}` missing on sign-up/Google sign-in)**:
   - **Root cause**: `UserModel.toMap()` added `'walletBalancePkr'`, which was missing from `hasOnlyAllowedFields(allowed)` in `firestore.rules` `isValidUser(data)`, causing `PERMISSION_DENIED` on every create. `AuthController.selectRole()` also silently swallowed errors.
   - **Fix**: Updated `firestore.rules` (via `firestore-rules-author`) to allow optional `walletBalancePkr`, all Phase 2 fields on `drivers`/`rides`/`offers`, added `walletTransactions` rule, and enforced `role in ['passenger', 'driver']` on create while preserving Console-assigned `'admin'` on update. Updated `auth_repository.dart` (`_ensureProfileExists` for sign-in & Google sign-in) and `auth_controller.dart` (surfaces errors, routes missing-profile logins to Role Selection, maps Firebase error codes to friendly messages). Added `test/auth_profile_test.dart`.
   - **Admin role in Firestore**: Field `role`, value `"admin"` (set on `users/{uid}` in Firebase Console — clients can never self-assign `"admin"`).
2. **Part A — Location & Map Fixes**:
   - Photon primary (`https://photon.komoot.io/api/`) with lat/lon bias + Nominatim fallback (`countrycodes=pk`, ~40km `viewbox`, `bounded=0`, max 1 req/s).
   - Pakistan-aware sector parsing & query contextualization (`E-11`, `F-7 Markaz`, `Blue Area`, `G-13/4`, `Bahria Town`, `DHA`, `Saddar`).
   - Haversine distance ranking, 60 km local filter + "Search in all of Pakistan" chip, dedup within 250 m, recent searches cached in `SharedPreferences`, stale request token guard, >150 km rejection warning, <200 m confirmation dialog.
   - Added `test/location_search_test.dart` (including mocked Islamabad E-11 vs Lahore test).
3. **Part B — Logo & Branding**:
   - Original SVG brand assets in `assets/brand/` (`logo_mark.svg`, `logo_mark_dark.svg`, `logo_full.svg`).
   - PWA `web/manifest.json` (`display: standalone`) + Open Graph / theme-color / title in `web/index.html`.
   - Added `AboutScreen` (`/about`) + `docs/BRAND.md`.
   - Hidden "Try Demo Mode" behind `kDebugMode` on `auth_screen.dart`.
   - Friendly auth error messages (including `configuration-not-found`).
4. **Part C — Performance, Hosting, Platforms, Security & Viva Docs**:
   - All verified in `docs/PERFORMANCE.md`, `docs/SCALABILITY.md`, `docs/PLATFORM_NOTES.md`, `docs/VIVA_GUIDE.md`.

### Live Deployment (Complete)
- Fixed map default center to Islamabad (`33.6844, 73.0479`) and auto-recenter map camera on GPS updates (`passenger_home_screen.dart`).
- Upgraded place search to query Photon + Nominatim in parallel, try shorter query variants, and auto-widen beyond 60 km (`nominatim_service.dart`).
- Added `/admin` route guard, post-login admin redirect, and Passenger↔Admin toggle (`app_router.dart`, `auth_screen.dart`, `splash_screen.dart`, `admin_home_screen.dart`).
- Deployed live to **https://mobile-computing-b047c.web.app**.

### Super-App Upgrade (Stages 0–5 Complete)
- **Stage 0**: Cleaned leftover Lahore default/fallback strings in `location_service.dart`, `driver_model.dart`, `saved_places_screen.dart`, `demo_seed_service.dart`.
- **Stage 1**: Added public `LandingPageScreen` at `/`, 5-tab `HomeHubScreen` (`/home`) with 10-service grid, and `VehicleTypeModel` (6 ride + 4 cargo types with per-type fare formulas).
- **Stage 2**: Added `DeliveryScreen` (`/delivery`) for Parcel & Cargo with weight class surcharge, vehicle picker, fragile flag, receiver details, and handover PIN.
- **Stage 3**: Added `demoSimulatorProvider` switch (Admin/Debug screen) spawning 3 simulated offers (2s, 4s, 6s) with auto-tracking.
- **Stage 4**: Added `OffersTabScreen` (`/offers`) with promos & referral code copy card; wired `/home` post-login for passengers.
- **Stage 5**: Updated `docs/VIVA_GUIDE.md` with super-app sections & honest simulator note.

---

## Commands to Run

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
flutter build web --no-wasm-dry-run
npx -y firebase-tools@latest emulators:start
```

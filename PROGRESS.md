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

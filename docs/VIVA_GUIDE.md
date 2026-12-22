# FairGo — Viva Defense Guide

## 1. Problem Statement
Traditional ride-hailing apps use opaque surge pricing and rigid driver assignment. **FairGo** is an inDrive-inspired platform tailored for Pakistan (PKR) that lets passengers **propose their own fair fare**, lets nearby verified drivers accept or counter-offer in real time, and adds transparency and safety features (**Fair Price Meter**, **4-digit Trip PIN**, **SOS**, **In-App Chat**, **Urdu RTL**).

## 2. Technology Choices
- **Flutter + Dart**: Single codebase producing responsive Web (Chrome), Android, and iOS apps with Material 3.
- **Riverpod 3 (`Notifier`)**: Compile-safe state management with clean separation between UI and business logic (`lib/core/`, `lib/features/*`).
- **Firebase (Spark Plan)**: Auth, Firestore real-time streams + transactions, Storage, Hosting, and FCM — **zero Cloud Functions** and zero backend server costs.
- **flutter_map + OpenStreetMap + OSRM + Nominatim**: Zero Google Maps billing while providing full interactive maps, autocomplete search, and road-accurate polylines/ETAs.

## 3. Core Architecture & Ride State Machine
See Mermaid diagrams in [DIAGRAMS.md](DIAGRAMS.md).
- `RideStatus` (`lib/features/rides/domain/ride_model.dart`) enforces:
  `requested → offered → accepted → arriving → inProgress → completed / cancelled`
- Invalid skips (e.g., `requested → completed`) throw `InvalidRideTransitionException`.

## 4. Offer Negotiation & Atomic Locking
In `lib/features/rides/data/ride_repository.dart`:
- `acceptOffer()` runs a **Firestore transaction** that re-reads the ride document, verifies it is still open, atomically transitions it to `accepted`, assigns `driverId` + `agreedFarePkr`, marks the chosen offer `accepted`, and declines all sibling pending offers.
- This prevents **double-booking / race conditions** if a passenger taps two offers rapidly or a ride is cancelled concurrently.

## 5. Pricing Formula & Fair Price Meter
In `lib/features/rides/domain/pricing_config.dart`:
$$\text{SuggestedFare} = \max\Big(\text{minFare},\; (\text{baseFare} + \text{distanceKm} \times \text{perKm} + \text{durationMin} \times \text{perMin}) \times \text{surge}\Big)$$
Rounded to the nearest PKR 10. Defaults: base PKR 80, PKR 28/km, PKR 4/min, min PKR 120.
- **Green** (`≤ 105%`): Fair / Great Deal
- **Amber** (`106–120%`): Slightly High
- **Red** (`> 120%`): Overpriced

## 6. Super-App Additions (Landing, Home Hub, Vehicle Types, Cargo, Simulator)
- **Public Landing Page (`/`)**: Responsive storefront for logged-out visitors (`landing_page_screen.dart`).
- **Home Hub (`/home`)**: 5-tab bottom nav (`Home`, `Activity`, `Wallet`, `Offers`, `Account`) with 10-service grid (`home_hub_screen.dart`).
- **Vehicle Types (`vehicle_type_model.dart`)**: Bike, Auto, Economy, Comfort (AC), Premium, XL (6-Seater) + Courier Bike, Small Van, Pickup, Truck — each with its own base/km/min/minFare config.
- **Parcel & Cargo Delivery (`/delivery`)**: Reuses FairGo pricing + negotiation + receiver handover PIN (`delivery_screen.dart`).
- **Demo Simulator**: Admin/debug-only toggle (`demoSimulatorProvider` in `demo_seed_screen.dart`) that spawns 3 clearly-labelled simulated offers (2s, 4s, 6s) and auto-tracks trips for solo viva demos.

## 7. 25 Likely Viva Questions & Answers

1. **Why not Google Maps?** To eliminate billing/API keys for a university project; `flutter_map`, OSM, OSRM, and Nominatim are free and open (`lib/core/config/app_config.dart`).
2. **How do you prevent race conditions when accepting an offer?** Using `FirebaseFirestore.runTransaction` inside `RideRepository.acceptOffer` (`ride_repository.dart`).
3. **What prevents a user from becoming Admin?** `firestore.rules` restricts `users/{uid}.role` to `'passenger'` or `'driver'` only.
4. **Can a driver mark themselves verified?** No — `firestore.rules` forces `verified == false` on create and makes it immutable on client update.
5. **Can a driver edit their offer price after submission?** No — `offers` update rule restricts `affectedKeys()` to `['status']` only.
6. **How do you avoid excessive Firestore write costs?** Location updates are throttled (every 5 s **and** only if moved ≥ 20 m) in `driver_controller.dart`, and all queries use `.limit()`.
7. **How does offline mode work?** Firestore persistence is enabled in `main.dart` (`persistenceEnabled: true`) plus a global `ConnectivityBanner` (`connectivity_banner.dart`).
8. **How is Urdu RTL implemented?** `AppLocalizations` (`lib/core/l10n/app_localizations.dart`) provides EN/UR strings and Flutter automatically flips layout directionality when `locale` switches to `Locale('ur')`.
9. **How do you handle desktop Chrome vs real phones?** `PhoneFrameWrapper` (`phone_frame_wrapper.dart`) frames wide viewports at ~390×844 and renders full-screen on phones.
10. **Why manual Dart models instead of `freezed`?** Faster builds and zero `build_runner`/analyzer conflicts on Dart 3.13.4 while keeping strict null safety and immutability.
11. **How is the Fair Price Meter calculated?** Ratio of `offerPrice / suggestedPrice` in `FairPriceEvaluator.evaluate()` (`pricing_config.dart`).
12. **What is the Trip PIN for?** Safety verification so the right passenger enters the right car (`driver_home_screen.dart` checks `ride.tripPin`).
13. **How does SOS work?** Displays Police (`15`) & Rescue (`1122`) and records an `SosEventModel` with live GPS (`passenger_home_screen.dart`).
14. **How do you keep Nominatim from rate-limiting the app?** 400 ms search debounce (`destination_search_sheet.dart`), 1 req/s rate guard, TTL cache, and Lahore fallback places (`nominatim_service.dart`).
15. **How are OSRM routes cached?** In-memory TTL cache (15 min) keyed by rounded coordinates (`osrm_service.dart`).
16. **How do deferred imports help web performance?** Admin and Earnings (`fl_chart`) bundles load lazily via `deferred as` in `app_router.dart`.
17. **What prevents ratings tampering?** `firestore.rules` sets `allow update, delete: if false;` on `ratings/{ratingId}`.
18. **How is driver average rating updated?** Transactional recalculation in `RideRepository.createRatingAndRecalculateDriver`.
19. **Where is chat security enforced?** Only ride participants (`passengerId` or `driverId`) can read/create `rides/{rideId}/messages` (`firestore.rules`).
20. **What are the demo promo codes?** `FAIR20`, `UNI50`, and `WELCOME100` (`wallet_promo_models.dart`).
21. **How do you test without Cloud Functions?** All logic runs client-side with transactions, Demo Mode simulates live offers & tracking, and `firebase.json` configures local Auth/Firestore/Storage emulators.
22. **What does NOT scale as-is?** Public OSRM/Nominatim demo servers, client-side fare/wallet authority, and raw Firestore GPS telemetry (`docs/SCALABILITY.md`).
23. **How would you upgrade for 100k users?** Move pricing/wallet to Cloud Functions, add App Check, self-host OSRM, shard by city, stream GPS via RTDB/Redis.
24. **Why Riverpod `Notifier` instead of `ChangeNotifier`?** Immutable state, zero BuildContext lookup issues, compile-time safety, and clean testability (`app_providers.dart`).
25. **How do you verify code quality?** `flutter analyze` (0 issues), `flutter test` (24/24 passing), `flutter build web --release`.
26. **How does the PWA work and why is it free to install on any phone?** `web/manifest.json` declares standalone display, icons, and shortcuts, while `web/sw.js` caches the app shell for offline resilience; any browser can install it directly from Firebase Hosting with zero store fees.
27. **Why does iOS use "Add to Home Screen" instead of the App Store?** Apple restricts `beforeinstallprompt` on iOS Safari, so users tap Share → Add to Home Screen to launch FairGo full-screen without paying the \$99/year Apple Developer fee.
28. **What would it take to publish on Google Play and the App Store?** A \$25 one-time Google Play account + signed AAB keystore, and a \$99/year Apple Developer account + Xcode signing/review + App Privacy declarations + push notification entitlements.

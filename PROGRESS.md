# FairGo — Progress & Agent Handoff

> **Last updated:** 2026-12-20
> **Project root:** `/Users/mfaheemulhassan/Desktop/FairGo`
> **Firebase project:** `mobile-computing-b047c` (Spark free plan — NO Cloud Functions)
> **Run target:** Chrome (`flutter run -d chrome`) with automatic ~390×844 phone frame via `PhoneFrameWrapper`.

---

## Completed Milestones (Phase 1)

1. **Project Scaffold & Tooling**
   - `flutter create --org com.fairgo --project-name fairgo --platforms=android,ios,web .`
   - `git init` initialized in project root.
   - Strict `analysis_options.yaml`.
   - Dependencies installed: `flutter_riverpod` (3.5.0), `riverpod_annotation`, `go_router`, `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `firebase_messaging`, `google_sign_in`, `flutter_map`, `latlong2`, `geolocator`, `http`, `intl`, `image_picker`, `shared_preferences`, `uuid`, `shimmer`, `cached_network_image`, `google_fonts`, `geoflutterfire_plus`, `flutter_localizations`.

2. **Firebase Configuration**
   - Configured `mobile-computing-b047c` via `flutterfire configure --platforms=android,web`.
   - Generated: `lib/firebase_options.dart`, `web/firebase-messaging-sw.js`, `firebase.json`.
   - Note: iOS app was registered on Firebase, but local `flutterfire` threw a Ruby `xcodeproj` LoadError when injecting the iOS plist. To finish iOS later: install CocoaPods/xcodeproj gem or fetch `GoogleService-Info.plist` via Firebase CLI.

3. **Core Layer (`lib/core/`)**
   - `config/app_config.dart` — OSM/Nominatim/OSRM URLs, Lahore fallback coords, pricing defaults, collection names.
   - `theme/app_colors.dart` & `theme/app_theme.dart` — Deep green (`#0F5C3E`) + amber (`#F5A623`), Material 3 light & dark themes.
   - `l10n/app_localizations.dart` — English + Urdu (full RTL support).
   - `providers/app_providers.dart` — Riverpod 3 `Notifier` providers for theme, locale, onboarding, Firebase readiness, and services.
   - `services/location_service.dart`, `nominatim_service.dart`, `osrm_service.dart`.
   - `utils/formatters.dart`, `utils/geohash.dart`.
   - `widgets/phone_frame_wrapper.dart`, `fairgo_logo.dart`, `fairgo_button.dart`, `state_views.dart`.
   - `router/app_router.dart` — `go_router` routes: `/`, `/onboarding`, `/auth`, `/role`, `/passenger`, `/driver`, `/profile`, `/debug`.

4. **Domain Models & Security Rules**
   - Typed immutable manual models (avoiding codegen fragility on Dart 3.13):
     - `UserModel` (`lib/features/auth/domain/user_model.dart`)
     - `DriverModel`, `DriverVehicleInfo`, `DriverDocuments`, `DriverLocation` (`lib/features/rides/domain/driver_model.dart`)
     - `PricingConfig`, `FareBreakdown`, `PricingCalculator` (`lib/features/rides/domain/pricing_config.dart`)
     - `RideModel`, `RideStatus` state machine, `RidePlace`, `PaymentMethod` (`lib/features/rides/domain/ride_model.dart`)
     - `OfferModel` (`lib/features/rides/domain/offer_model.dart`)
     - `MessageModel` (`lib/features/rides/domain/message_model.dart`)
     - `RatingModel`, `SavedPlaceModel`, `SosEventModel` (`lib/features/rides/domain/safety_and_places_models.dart`)
   - `firestore.rules` — Authored via `firestore-rules-author` subagent. Enforces auth, ownership, driver `verified` immutability, strict ride/offer state machines, participant-only chat, immutable ratings, owner-only saved places & SOS, default deny catch-all.
   - `storage.rules` — User avatar upload (owner-only, <5MB image) + private driver documents (<10MB image/pdf).
   - `firestore.indexes.json` — Composite indexes for rides, drivers, offers, savedPlaces, ratings.

5. **UI & Features**
   - Animated Splash Screen (`splash_screen.dart`)
   - 3-Slide Onboarding with EN/اردو toggle (`onboarding_screen.dart`)
   - Auth Screen: Email/Password sign in/up, Google Sign-In, Demo Mode (`auth_screen.dart`)
   - Role Selection (`role_selection_screen.dart`)
   - Profile Screen: Avatar picker/upload, editable name/phone, dark mode toggle, EN/اردو RTL toggle, link to Debug/Seed screen (`profile_screen.dart`)
   - Passenger Home Screen (`passenger_home_screen.dart`):
     - Live `flutter_map` OpenStreetMap tiles (with dark-mode color filter)
     - Ambient animated car markers (`animated_car_marker.dart`)
     - Destination search modal with Nominatim autocomplete (`destination_search_sheet.dart`)
     - OSRM route preview + distance/ETA + fare stepper (`fare_proposal_sheet.dart`)
     - Incoming driver offer cards with accept/decline + demo offer simulator (`offers_list_sheet.dart`)
     - Active ride tracking sheet with SOS button & trip completion (`active_ride_sheet.dart`)
     - Cancel ride dialog with reason selection (`cancel_ride_dialog.dart`)
   - Driver Home shell (`driver_home_screen.dart`) — Phase 2 preview
   - Demo Seed & Pricing Sandbox screen (`demo_seed_screen.dart`)

6. **Tests & Docs**
   - `test/pricing_test.dart`
   - `test/ride_state_machine_test.dart`
   - `test/widget_test.dart`
   - `ARCHITECTURE.md` & `README.md`

---

## Key Decisions Log

- **Manual typed models instead of `freezed` / `build_runner`**: Faster builds, zero analyzer version conflicts on Dart 3.13.4, full null safety.
- **Riverpod 3 `Notifier` API instead of `StateProvider` / `StateNotifierProvider`**: Zero legacy imports or deprecation warnings on `flutter_riverpod 3.5.0`.
- **Demo Mode built alongside live Firebase**: Lets graders and developers test every ride flow immediately in Chrome even before deploying Firestore rules or enabling Auth providers in the Firebase Console.
- **Strict `firestore.rules` vs Demo Seeding**: `drivers/{driverId}` forbids clients from setting `verified: true`. To seed verified demo drivers into Firestore for production tests, use the Firebase Console / Admin SDK or temporarily relax the rule during seeding.

---

## Known Issues / Limitations

- iOS `GoogleService-Info.plist` injection skipped during `flutterfire configure` due to missing Ruby `xcodeproj` gem locally.
- Driver live bidding UI, in-ride chat screen, rating submission dialog, saved places CRUD, and FCM web notification token registration are queued for **Phase 2**.
- `firestore.rules` dry-run validation should be run locally via Firebase CLI (`npx -y firebase-tools@latest deploy --only firestore:rules --dry-run --project mobile-computing-b047c`).

---

## Exact Next Steps (Phase 2)

1. Enable **Email/Password** and **Google** sign-in in Firebase Console for `mobile-computing-b047c`, and create the Firestore database (Standard mode).
2. Deploy rules & indexes:
   `npx -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes,storage --project mobile-computing-b047c`
3. Build **Driver Mode** (`lib/features/driver/`): online toggle writing `location`/`geohash` to `drivers/{uid}`, live feed of `requested`/`offered` rides via `geoflutterfire_plus`, send counter-offer modal, ride status progression buttons (`arriving -> inProgress -> completed`).
4. Build **In-Ride Chat** (`rides/{rideId}/messages`), **Post-Ride Rating Dialog** (`ratings/{id}`), **Saved Places** CRUD (`savedPlaces`), and **Ride History**.
5. Wire **FCM push notifications** (foreground banner + web service worker VAPID key).
6. Add iOS `GoogleService-Info.plist` and test on physical Android/iOS devices.

---

## Commands to Run

```bash
flutter analyze
flutter test
flutter run -d chrome
```

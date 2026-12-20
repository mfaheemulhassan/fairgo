# FairGo — Architecture

FairGo is a cross-platform Flutter + Firebase ride-hailing app using the **inDrive-style fare negotiation** model. It runs on the **Firebase Spark (free) plan** with zero Cloud Functions — all business logic runs client-side with Firestore transactions and strict security rules.

## Layer Structure (Clean Architecture + Riverpod)

```text
lib/
  core/
    config/         AppConfig (OSM/OSRM/Nominatim endpoints, pricing defaults, collections)
    l10n/           AppLocalizations (English + Urdu with full RTL support)
    providers/      Riverpod Notifiers (themeMode, locale, firebaseReady, services)
    router/         go_router configuration
    services/       LocationService, NominatimService, OsrmService
    theme/          Material 3 light & dark themes (deep green + amber)
    utils/          PKR/distance/duration formatters, haptics, geohash encoder
    widgets/        PhoneFrameWrapper (~390x844 on web), FairGoLogo, FairGoButton, skeletons
  features/
    onboarding/     Animated Splash + 3-slide Onboarding
    auth/           Firebase Auth (Email/Password + Google), Role selection, Profile + Storage upload
    rides/          Domain models, PricingCalculator, RideRepository, DemoSeedService, Passenger map flow
    driver/         Driver mode shell (Phase 2 preview)
    debug/          Demo Seed & Pricing Sandbox screen
```

## Data Flow Diagram

```mermaid
flowchart LR
  UI["Passenger UI (Flutter + Riverpod)"]
  Loc["Geolocator"]
  Nom["Nominatim API (Search & Reverse Geocode)"]
  OSRM["OSRM Public API (Route Polyline, Distance, ETA)"]
  Price["PricingCalculator (PKR Fair Fare)"]
  FS["Cloud Firestore (Real-time Streams & Transactions)"]
  Auth["Firebase Auth (Email + Google)"]
  Store["Firebase Storage (Avatars & Docs)"]
  Rules["firestore.rules + storage.rules"]

  UI --> Loc
  UI --> Nom
  UI --> OSRM
  OSRM --> Price
  Price --> UI
  UI --> Auth
  UI --> Store
  UI --> FS
  Rules -.protects.-> FS
  Rules -.protects.-> Store
```

## Ride Lifecycle State Machine

```mermaid
stateDiagram-v2
  [*] --> requested: Passenger creates ride
  requested --> offered: Driver submits offer
  requested --> accepted: Direct accept
  offered --> accepted: Passenger accepts offer
  accepted --> arriving: Driver en route to pickup
  arriving --> inProgress: Passenger picked up
  inProgress --> completed: Trip finished
  requested --> cancelled: Cancelled
  offered --> cancelled: Cancelled
  accepted --> cancelled: Cancelled
  arriving --> cancelled: Cancelled
  inProgress --> cancelled: Cancelled
  completed --> [*]
  cancelled --> [*]
```

## Firestore Collections

- `users/{userId}` — Profile, role (`passenger` | `driver`), rating, preferred language
- `drivers/{driverId}` — Vehicle info, documents, `isOnline`, `verified`, `location`, `geohash`, `geo`
- `rides/{rideId}` — Route, fare proposal/agreement, status machine, assigned driver
- `rides/{rideId}/offers/{offerId}` — Driver bids (`price`, `etaMinutes`, `status`)
- `rides/{rideId}/messages/{messageId}` — In-ride participant chat
- `ratings/{ratingId}` — Immutable post-trip ratings (1..5 stars)
- `savedPlaces/{placeId}` — Owner-only saved locations
- `sosEvents/{eventId}` — Safety SOS event logs with live GPS
- `config/pricing` — Configurable base/per-km/per-min/surge pricing in PKR

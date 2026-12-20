# FairGo — Scalability & Security Review

## Security Audit Summary

Both `firestore.rules` and `storage.rules` were reviewed against common ride-hailing threat models:

| Attack Vector | Status | How FairGo Blocks It |
|---|---|---|
| User escalating `role` to `admin` | **Blocked** | `firestore.rules` validates `role` is only `'passenger'` or `'driver'` |
| Driver self-verifying (`verified: true`) | **Blocked** | `create` requires `verified == false`; `update` enforces `verified` immutable |
| Driver editing offer price after acceptance | **Blocked** | `offers` update restricts modified keys to `['status']` only |
| Passenger reading another passenger's ride | **Blocked** | Ride `read` requires `passengerId == uid`, `driverId == uid`, or online verified driver viewing open requests |
| Modifying/deleting ratings after posting | **Blocked** | `ratings/{ratingId}` sets `allow update, delete: if false;` |
| Unauthenticated reads/writes | **Blocked** | Default catch-all denies every unlisted path (`allow read, write: if false;`) |
| Oversized/non-image avatar uploads | **Blocked** | `storage.rules` enforces `size < 5MB` and `contentType.matches('image/.*')` |

> **Honest Note:** On the Firebase **Spark (free) plan** without Cloud Functions, client code still constructs `suggestedFarePkr` and `agreedFarePkr`. Security rules enforce types, ranges, ownership, and state transitions — not cryptographic fare attestation.

## What Scales Well Today

- **Firebase Authentication**: Scales automatically to millions of MAUs.
- **Firebase Hosting (CDN)**: Global edge caching with `max-age=31536000, immutable` headers configured in `firebase.json`.
- **Cloud Firestore**: Scales horizontally for document reads/writes when properly indexed (`firestore.indexes.json`) and bounded with `.limit()`.

## What Does NOT Scale As-Is

1. **Public OSRM & Nominatim Demo Servers**: Strictly rate-limited (Nominatim: max 1 req/sec). High concurrent users will hit HTTP 429 or bans.
2. **Client-Side Business Logic (Spark Plan)**: Fare calculation, promo code validation, and wallet ledger updates cannot be fully tamper-proof without a trusted server.
3. **High-Frequency Driver Location Writes**: Writing GPS updates directly to Firestore every few seconds becomes expensive at thousands of concurrent drivers.

## Production Upgrade Path

1. **Upgrade to Firebase Blaze Plan** with strict **budget alerts** (e.g., \$10/\$25/\$50 thresholds).
2. **Move Sensitive Logic to Cloud Functions (v2)**: Fare calculation, promo redemption, atomic wallet debit/credit, and admin custom claims (`admin: true`).
3. **Enable Firebase App Check** (Play Integrity / DeviceCheck / reCAPTCHA Enterprise) to block unauthorized API clients.
4. **Replace Public Routing/Geocoding**: Self-host OSRM + Photon/Pelias or switch to Mapbox / Google Maps Platform with server-side key restriction.
5. **High-Frequency Location Layer**: Stream driver telemetry via Firebase Realtime Database or a WebSocket/Redis service, syncing only ride checkpoints to Firestore.
6. **Regional Sharding by City**: Partition `drivers` and `rides` by `cityId` (e.g., `cities/lahore/drivers`) to reduce index hotspotting.

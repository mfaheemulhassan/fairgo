# FairGo — Testing Report

**Date:** 2026-12-20
**Platform:** Flutter 3.47.5 (Dart 3.13.4) — Chrome Web (`flutter build web`) & Cross-Platform Mobile-First
**Firebase Project:** `mobile-computing-b047c` (Spark Free Plan)

## Automated Test Results

| Test Suite | Tests | Status |
|---|---|---|
| `test/pricing_test.dart` | Pricing calculation, minimum fare, surge multiplier, negative clamping, stepper bounds | PASS |
| `test/ride_state_machine_test.dart` | Happy-path lifecycle, invalid skip rejection, cancellation from active states, terminal state lock | PASS |
| `test/fair_price_and_promo_test.dart` | Fair Price Meter (green/amber/red), Promo code matching/caps, Offer expiry countdown | PASS |
| `test/widget_test.dart` | `FairGoLogo` renders cleanly with theme | PASS |

## Static Analysis & Build Verification

- `flutter analyze`: **0 errors, 0 warnings**
- `flutter build web --no-wasm-dry-run`: **Success (`build/web`)**
- `firestore.rules` dry-run compilation: **Compiled successfully**

## Firebase Emulator Suite Configuration

Emulators are pre-configured in `firebase.json`:
- Auth: `localhost:9099`
- Firestore: `localhost:8080`
- Storage: `localhost:9199`
- Emulator UI: `localhost:4000`

Start command:
```bash
npx -y firebase-tools@latest emulators:start
```

## Security Verification Summary

- Users can edit only their own profile documents.
- Drivers cannot self-verify (`verified` is immutable by clients).
- Only assigned drivers can progress ride status (`accepted -> arriving -> inProgress -> completed`).
- Only ride participants can read/send messages in `rides/{rideId}/messages`.
- Ratings are strictly immutable after creation (`allow update, delete: if false`).
- Default catch-all denies all unlisted paths.

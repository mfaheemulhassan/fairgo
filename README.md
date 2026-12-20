# FairGo 🚗

A modern, real-time, inDrive-style ride-hailing app built with **Flutter**, **Riverpod**, **Firebase (Spark plan)**, and **OpenStreetMap / OSRM** (zero Google Maps billing).

Passengers propose their own fair fare in **PKR**, nearby drivers accept or counter-offer, and passengers pick the best ride with transparent pricing and built-in safety (SOS + live tracking).

## Features (Phase 1)

- **Design System**: Material 3, deep green + amber brand palette, light & dark mode toggle, English + **Urdu (RTL)** localization, smooth animations, shimmer skeletons, haptics.
- **Responsive Mobile-First Web Layout**: Automatically renders inside a ~390×844 phone frame on wide desktop Chrome viewports while staying full-screen on Android/iOS.
- **Onboarding & Auth**: Animated splash screen, 3-slide onboarding, Email/Password & Google Sign-In, Role Selection (Passenger/Driver), Profile editing with avatar upload to Firebase Storage, plus a **Demo Mode** for instant testing.
- **Passenger Ride Flow**:
  - Live OpenStreetMap (`flutter_map`) with animated nearby car markers
  - Destination search with Nominatim autocomplete (+ Lahore demo fallbacks)
  - OSRM route preview with distance & ETA
  - Dynamic **Suggested Fair Price** (base + per km + per min + surge)
  - Fare stepper (+/- PKR 20) & payment method selector (Cash / Wallet placeholder)
  - Live incoming driver offer cards (animated, accept/decline, demo simulator)
  - Live driver tracking along pickup route, SOS safety button, cancel with reason
- **Security Rules & Indexes**: Strict `firestore.rules`, `storage.rules`, and `firestore.indexes.json` ready to deploy.
- **Unit Tests**: Pricing engine & ride state machine coverage.

## Setup & Commands

```bash
# Install dependencies
flutter pub get

# Run static analysis
flutter analyze

# Run unit & widget tests
flutter test

# Run in Chrome (desktop preview framed at ~390x844)
flutter run -d chrome

# Deploy Firestore & Storage rules + indexes
npx -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes,storage --project mobile-computing-b047c
```

## Documentation

- [ARCHITECTURE.md](ARCHITECTURE.md) — Clean architecture, Mermaid data flow & state machine diagrams
- [PROGRESS.md](PROGRESS.md) — Detailed milestone status and agent handoff guide

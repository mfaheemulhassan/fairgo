# FairGo — Performance Engineering Report

## Measured Optimizations (Before vs After)

| Area | Before (Phase 1/2 Baseline) | After (Final Phase) |
|---|---|---|
| **Destination Search** | 350 ms debounce, no cache, repeated Nominatim hits | **400 ms debounce**, **10-min TTL in-memory cache**, **max 1 req/sec rate limiter** (`nominatim_service.dart`) |
| **OSRM Route Lookups** | Fetched on every re-selection | **15-min TTL in-memory cache** keyed by rounded lat/lng (`osrm_service.dart`) |
| **Driver Location Writes** | Every 12 s unconditionally | **Throttled to 5 s AND >= 20 m movement** (`driver_controller.dart`) — eliminates stationary Firestore writes |
| **Map & Marker Repaints** | Map shared layer tree with overlays | Wrapped `FlutterMap` in **`RepaintBoundary`** (`passenger_home_screen.dart`) |
| **Web Initial Bundle** | Eagerly loaded Admin Console & `fl_chart` earnings screen | **Deferred imports (`deferred as`)** for `admin_home_screen.dart` and `driver_earnings_screen.dart` (`app_router.dart`) |
| **Web First-Paint Experience** | Blank white screen while Flutter WASM/JS boots | Lightweight CSS gradient loading screen in `web/index.html`, dismissed on `flutter-first-frame` |
| **Icon Font Tree-Shaking** | Unoptimized icon sets | MaterialIcons reduced **98.9%** (1.6 MB → ~18 KB); CupertinoIcons reduced **99.4%** (257 KB → 1.4 KB) |
| **Firestore Query Bounds** | Unbounded snapshots risky on large collections | Every list query uses **`.limit()`** (`ride_repository.dart`) + offline persistence enabled (`main.dart`) |

## Build Size Measurement (Actual Measured Output)

Measured after `flutter build web --release --no-wasm-dry-run`:
- Total `build/web` directory: **42 MB** (includes CanvasKit engine + deferred chunks)
- `build/web/main.dart.js`: **3.7 MB**
- `MaterialIcons-Regular.otf`: **17.9 KB** (98.9% tree-shaken reduction from 1.65 MB)
- `CupertinoIcons.ttf`: **1.47 KB** (99.4% tree-shaken reduction from 257 KB)
- `AttributionLayerInfoIcons.ttf`: **1.15 KB** (49.8% reduction from 2.29 KB)

## Remaining Performance Opportunities (Production)

- Migrate `google_fonts` fallback to bundled variable fonts if custom typography is desired offline.
- Use `geohash` prefix range queries via `geoflutterfire_plus` for multi-city fleets exceeding 1,000 concurrent online drivers.
- Add server-side Redis cache in front of a self-hosted OSRM instance.

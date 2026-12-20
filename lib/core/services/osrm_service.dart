import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';

class RouteResult {
  const RouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMin,
    this.isEstimate = false,
  });

  final List<LatLng> points;
  final double distanceKm;
  final double durationMin;
  final bool isEstimate;
}

class _RouteCacheEntry {
  _RouteCacheEntry(this.route, this.expiresAt);
  final RouteResult route;
  final DateTime expiresAt;
  bool get isValid => DateTime.now().isBefore(expiresAt);
}

/// Free OSRM public routing service for polyline, distance, and ETA.
/// - Includes in-memory TTL cache (15 min) keyed by rounded start/end coords.
/// - Falls back to a smooth great-circle estimate if the public server is busy.
class OsrmService {
  OsrmService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, _RouteCacheEntry> _cache = {};
  static const Duration _cacheTtl = Duration(minutes: 15);

  String _cacheKey(LatLng start, LatLng end) {
    return '${start.latitude.toStringAsFixed(3)},${start.longitude.toStringAsFixed(3)}'
        '->${end.latitude.toStringAsFixed(3)},${end.longitude.toStringAsFixed(3)}';
  }

  Future<RouteResult> getRoute(LatLng start, LatLng end) async {
    final key = _cacheKey(start, end);
    final cached = _cache[key];
    if (cached != null && cached.isValid) return cached.route;

    try {
      final uri = Uri.parse(
        '${AppConfig.osrmBaseUrl}/route/v1/driving/'
        '${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
        '?overview=full&geometries=geojson',
      );
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 7));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final routes = data['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          final route = routes.first as Map<String, dynamic>;
          final distanceMeters = (route['distance'] as num?)?.toDouble() ?? 0;
          final durationSec = (route['duration'] as num?)?.toDouble() ?? 0;
          final geom = route['geometry'] as Map<String, dynamic>?;
          final coords = geom?['coordinates'] as List<dynamic>? ?? const [];

          final points = <LatLng>[];
          for (final c in coords) {
            final pair = c as List<dynamic>;
            if (pair.length >= 2) {
              points.add(
                LatLng(
                  (pair[1] as num).toDouble(),
                  (pair[0] as num).toDouble(),
                ),
              );
            }
          }

          if (points.length >= 2 && distanceMeters > 0) {
            final result = RouteResult(
              points: points,
              distanceKm: distanceMeters / 1000.0,
              durationMin: (durationSec / 60.0).clamp(1.0, 600.0),
            );
            _cache[key] = _RouteCacheEntry(
              result,
              DateTime.now().add(_cacheTtl),
            );
            return result;
          }
        }
      }
    } catch (_) {}

    final estimate = _estimateRoute(start, end);
    _cache[key] = _RouteCacheEntry(
      estimate,
      DateTime.now().add(const Duration(minutes: 2)),
    );
    return estimate;
  }

  RouteResult _estimateRoute(LatLng start, LatLng end) {
    final straightKm = _haversineKm(start, end);
    final roadKm = (straightKm * 1.28).clamp(0.5, 500.0);
    final durationMin = (roadKm / 24.0 * 60.0).clamp(3.0, 600.0);

    final pts = <LatLng>[];
    const steps = 16;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      pts.add(
        LatLng(
          start.latitude + (end.latitude - start.latitude) * t,
          start.longitude + (end.longitude - start.longitude) * t,
        ),
      );
    }

    return RouteResult(
      points: pts,
      distanceKm: roadKm,
      durationMin: durationMin,
      isEstimate: true,
    );
  }

  static double _haversineKm(LatLng a, LatLng b) {
    const r = 6371.0;
    final dLat = _toRad(b.latitude - a.latitude);
    final dLng = _toRad(b.longitude - a.longitude);
    final lat1 = _toRad(a.latitude);
    final lat2 = _toRad(b.latitude);
    final sinLat = math.sin(dLat / 2);
    final sinLng = math.sin(dLng / 2);
    final h = sinLat * sinLat +
        math.cos(lat1) * math.cos(lat2) * sinLng * sinLng;
    final c = 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
    return r * c;
  }

  static double _toRad(double deg) => deg * math.pi / 180.0;
}

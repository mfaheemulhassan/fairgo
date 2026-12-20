import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.title,
    required this.subtitle,
    required this.lat,
    required this.lng,
    this.distanceKm,
    this.city = '',
  });

  final String title;
  final String subtitle;
  final double lat;
  final double lng;
  final double? distanceKm;
  final String city;

  String get fullAddress => subtitle.isEmpty ? title : '$title, $subtitle';

  PlaceSuggestion withDistance(double km) => PlaceSuggestion(
        title: title,
        subtitle: subtitle,
        lat: lat,
        lng: lng,
        distanceKm: km,
        city: city,
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'subtitle': subtitle,
        'lat': lat,
        'lng': lng,
        'city': city,
      };

  factory PlaceSuggestion.fromJson(Map<String, dynamic> json) =>
      PlaceSuggestion(
        title: (json['title'] as String?) ?? '',
        subtitle: (json['subtitle'] as String?) ?? '',
        lat: (json['lat'] as num?)?.toDouble() ?? 0,
        lng: (json['lng'] as num?)?.toDouble() ?? 0,
        city: (json['city'] as String?) ?? '',
      );
}

class _CacheEntry<T> {
  _CacheEntry(this.value, this.expiresAt);
  final T value;
  final DateTime expiresAt;
  bool get isValid => DateTime.now().isBefore(expiresAt);
}

/// Pure helpers for Pakistan-aware geocoding, distance ranking, filtering, and deduping.
class LocationSearchHelper {
  const LocationSearchHelper._();

  static const List<String> knownCities = [
    'islamabad',
    'rawalpindi',
    'lahore',
    'karachi',
    'peshawar',
    'quetta',
    'faisalabad',
    'multan',
    'gujranwala',
    'sialkot',
    'abbottabad',
    'wah',
    'taxila',
  ];

  /// Detects Pakistan sector notation such as E-11, F-7 Markaz, G-13/4, H-8, I-10/2.
  static bool looksLikePakistanSector(String query) {
    final re = RegExp(
      r'\b([a-i]-\d{1,2}(/\d)?|blue area|markaz|bahria town|dha|saddar|gulberg|johar town)\b',
      caseSensitive: false,
    );
    return re.hasMatch(query);
  }

  static bool containsCityName(String query) {
    final lower = query.toLowerCase();
    return knownCities.any((c) => lower.contains(c));
  }

  /// Appends user's current city context if the query does not already name a city.
  static String buildContextualQuery(String rawQuery, {String? currentCity}) {
    final q = rawQuery.trim();
    if (q.isEmpty) return q;
    if (containsCityName(q)) return q;
    final city = currentCity?.trim();
    if (city != null && city.isNotEmpty) {
      if (looksLikePakistanSector(q)) {
        return '$q, $city, Pakistan';
      }
      return '$q, $city';
    }
    return q;
  }

  /// Haversine distance in kilometers.
  static double haversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  /// Computes distance from [biasCenter], deduplicates near-identical places,
  /// optionally filters out places beyond [maxRadiusKm], and sorts nearest first.
  static List<PlaceSuggestion> rankFilterAndDedupe({
    required List<PlaceSuggestion> raw,
    required LatLng biasCenter,
    double maxRadiusKm = 60.0,
    bool searchAllPakistan = false,
  }) {
    final withDist = raw
        .map(
          (p) => p.withDistance(
            haversineKm(
              biasCenter.latitude,
              biasCenter.longitude,
              p.lat,
              p.lng,
            ),
          ),
        )
        .toList();

    withDist.sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));

    final filtered = searchAllPakistan
        ? withDist
        : withDist
            .where((p) => (p.distanceKm ?? double.infinity) <= maxRadiusKm)
            .toList();

    final unique = <PlaceSuggestion>[];
    for (final candidate in filtered) {
      final normTitle = candidate.title.trim().toLowerCase();
      final isDup = unique.any((kept) {
        final sameTitle = kept.title.trim().toLowerCase() == normTitle;
        final close = haversineKm(
              kept.lat,
              kept.lng,
              candidate.lat,
              candidate.lng,
            ) <
            0.25;
        return sameTitle && close;
      });
      if (!isDup) unique.add(candidate);
    }
    return unique;
  }

  /// Builds Nominatim ~40 km viewbox (`left,top,right,bottom`).
  static String buildViewbox(LatLng center, {double halfKm = 40.0}) {
    final latDelta = halfKm / 111.0;
    final cosLat = math.cos(center.latitude * math.pi / 180.0).abs().clamp(0.2, 1.0);
    final lngDelta = halfKm / (111.0 * cosLat);
    final left = (center.longitude - lngDelta).toStringAsFixed(4);
    final top = (center.latitude + latDelta).toStringAsFixed(4);
    final right = (center.longitude + lngDelta).toStringAsFixed(4);
    final bottom = (center.latitude - latDelta).toStringAsFixed(4);
    return '$left,$top,$right,$bottom';
  }
}

/// Location-biased geocoding & reverse geocoding service:
/// 1. Primary: Photon (`https://photon.komoot.io/api/`) with lat/lon bias.
/// 2. Fallback: Nominatim with `countrycodes=pk`, ~40km viewbox, `bounded=0`, max 1 req/sec.
/// 3. TTL in-memory cache + nearest-first Haversine ranking + radius filtering.
class NominatimService {
  NominatimService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, _CacheEntry<List<PlaceSuggestion>>> _searchCache = {};
  final Map<String, _CacheEntry<String>> _reverseCache = {};
  DateTime? _lastNominatimRequestAt;

  static const String photonBaseUrl = 'https://photon.komoot.io/api/';
  static const Duration _searchTtl = Duration(minutes: 10);
  static const Duration _reverseTtl = Duration(minutes: 15);
  static const Duration _nominatimMinInterval = Duration(seconds: 1);

  static const List<PlaceSuggestion> fallbackPlaces = [
    // Islamabad / Rawalpindi
    PlaceSuggestion(
      title: 'Centaurus Mall',
      subtitle: 'F-8, Jinnah Avenue, Islamabad',
      lat: 33.7077,
      lng: 73.0498,
      city: 'Islamabad',
    ),
    PlaceSuggestion(
      title: 'F-7 Markaz (Jinnah Super)',
      subtitle: 'Sector F-7, Islamabad',
      lat: 33.7215,
      lng: 73.0565,
      city: 'Islamabad',
    ),
    PlaceSuggestion(
      title: 'Blue Area',
      subtitle: 'Jinnah Avenue, Islamabad',
      lat: 33.7104,
      lng: 73.0604,
      city: 'Islamabad',
    ),
    PlaceSuggestion(
      title: 'E-11 Markaz',
      subtitle: 'Sector E-11, Islamabad',
      lat: 33.6997,
      lng: 72.9746,
      city: 'Islamabad',
    ),
    PlaceSuggestion(
      title: 'F-10 Markaz',
      subtitle: 'Sector F-10, Islamabad',
      lat: 33.6914,
      lng: 73.0129,
      city: 'Islamabad',
    ),
    PlaceSuggestion(
      title: 'G-13/4',
      subtitle: 'Sector G-13, Islamabad',
      lat: 33.6493,
      lng: 72.9612,
      city: 'Islamabad',
    ),
    PlaceSuggestion(
      title: 'Islamabad Intl Airport',
      subtitle: 'Fateh Jang Road, Islamabad',
      lat: 33.5607,
      lng: 72.8516,
      city: 'Islamabad',
    ),
    PlaceSuggestion(
      title: 'Saddar Rawalpindi',
      subtitle: 'Cantt, Rawalpindi',
      lat: 33.5973,
      lng: 73.0479,
      city: 'Rawalpindi',
    ),
    // Lahore
    PlaceSuggestion(
      title: 'Liberty Market',
      subtitle: 'Gulberg III, Lahore',
      lat: 31.5112,
      lng: 74.3435,
      city: 'Lahore',
    ),
    PlaceSuggestion(
      title: 'Emporium Mall',
      subtitle: 'Johar Town, Lahore',
      lat: 31.4673,
      lng: 74.2662,
      city: 'Lahore',
    ),
    PlaceSuggestion(
      title: 'Packages Mall',
      subtitle: 'Walton Road, Lahore',
      lat: 31.4712,
      lng: 74.3547,
      city: 'Lahore',
    ),
    PlaceSuggestion(
      title: 'LUMS University',
      subtitle: 'DHA Phase 5, Lahore',
      lat: 31.4701,
      lng: 74.4095,
      city: 'Lahore',
    ),
    PlaceSuggestion(
      title: 'FAST NUCES Lahore',
      subtitle: 'Faisal Town, Lahore',
      lat: 31.4815,
      lng: 74.3030,
      city: 'Lahore',
    ),
  ];

  bool _canSendNominatim() {
    if (_lastNominatimRequestAt == null) return true;
    return DateTime.now().difference(_lastNominatimRequestAt!) >=
        _nominatimMinInterval;
  }

  Future<List<PlaceSuggestion>> search(
    String query, {
    LatLng? biasCenter,
    String? currentCity,
    double maxRadiusKm = 60.0,
    bool searchAllPakistan = false,
  }) async {
    final center =
        biasCenter ?? const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return LocationSearchHelper.rankFilterAndDedupe(
        raw: fallbackPlaces,
        biasCenter: center,
        maxRadiusKm: maxRadiusKm,
        searchAllPakistan: searchAllPakistan,
      );
    }

    final contextualQuery = LocationSearchHelper.buildContextualQuery(
      trimmed,
      currentCity: currentCity,
    );
    final cacheKey =
        '${contextualQuery.toLowerCase()}|${center.latitude.toStringAsFixed(2)},'
        '${center.longitude.toStringAsFixed(2)}|$searchAllPakistan';

    final cached = _searchCache[cacheKey];
    if (cached != null && cached.isValid) return cached.value;

    final rawResults = <PlaceSuggestion>[];

    final variants = <String>{
      contextualQuery,
      trimmed,
    };
    final words = trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length >= 3) {
      variants.add(words.take(3).join(' '));
      variants.add(words.take(2).join(' '));
    }

    Future<List<PlaceSuggestion>> queryPhoton(String q) async {
      final out = <PlaceSuggestion>[];
      try {
        final photonUri = Uri.parse(
          '$photonBaseUrl?q=${Uri.encodeQueryComponent(q)}'
          '&lat=${center.latitude}&lon=${center.longitude}&limit=8&lang=en',
        );
        final resp = await _client
            .get(
              photonUri,
              headers: const {'User-Agent': AppConfig.osmUserAgent},
            )
            .timeout(const Duration(seconds: 5));
        if (resp.statusCode == 200) {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          final features = (data['features'] as List<dynamic>?) ?? const [];
          for (final item in features) {
            final f = item as Map<String, dynamic>;
            final props = (f['properties'] as Map<String, dynamic>?) ?? const {};
            final country = (props['countrycode'] as String?)?.toLowerCase();
            if (country != null && country.isNotEmpty && country != 'pk') {
              continue;
            }
            final geom = (f['geometry'] as Map<String, dynamic>?) ?? const {};
            final coords = (geom['coordinates'] as List<dynamic>?) ?? const [];
            if (coords.length < 2) continue;
            final lng = (coords[0] as num).toDouble();
            final lat = (coords[1] as num).toDouble();
            final title = (props['name'] as String?) ??
                (props['street'] as String?) ??
                (props['district'] as String?) ??
                'Location';
            final subParts = [
              props['district'] as String?,
              props['city'] as String?,
              props['state'] as String?,
            ].whereType<String>().where((s) => s.isNotEmpty && s != title);
            out.add(
              PlaceSuggestion(
                title: title,
                subtitle: subParts.join(', '),
                lat: lat,
                lng: lng,
                city: (props['city'] as String?) ?? '',
              ),
            );
          }
        }
      } catch (_) {}
      return out;
    }

    Future<List<PlaceSuggestion>> queryNominatim(String q) async {
      final out = <PlaceSuggestion>[];
      if (!_canSendNominatim()) return out;
      _lastNominatimRequestAt = DateTime.now();
      try {
        final viewbox = LocationSearchHelper.buildViewbox(center, halfKm: 40.0);
        final uri = Uri.parse(
          '${AppConfig.nominatimBaseUrl}/search'
          '?q=${Uri.encodeQueryComponent(q)}'
          '&format=json&limit=8&addressdetails=1'
          '&countrycodes=pk&viewbox=$viewbox&bounded=0',
        );
        final response = await _client
            .get(
              uri,
              headers: const {'User-Agent': AppConfig.osmUserAgent},
            )
            .timeout(const Duration(seconds: 6));
        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body) as List<dynamic>;
          for (final item in decoded) {
            final map = item as Map<String, dynamic>;
            final display = (map['display_name'] as String?) ?? '';
            final parts = display.split(',');
            final title = parts.isNotEmpty ? parts.first.trim() : display;
            final subtitle = parts.length > 1
                ? parts
                    .sublist(1, parts.length.clamp(1, 4))
                    .join(',')
                    .trim()
                : '';
            final addr = (map['address'] as Map<String, dynamic>?) ?? const {};
            final city = (addr['city'] as String?) ??
                (addr['town'] as String?) ??
                (addr['state_district'] as String?) ??
                '';
            final lat = double.tryParse((map['lat'] as String?) ?? '');
            final lng = double.tryParse((map['lon'] as String?) ?? '');
            if (lat != null && lng != null) {
              out.add(
                PlaceSuggestion(
                  title: title,
                  subtitle: subtitle,
                  lat: lat,
                  lng: lng,
                  city: city,
                ),
              );
            }
          }
        }
      } catch (_) {}
      return out;
    }

    // 1. Run Photon & Nominatim in parallel on the primary query.
    final parallelBatches = await Future.wait([
      queryPhoton(contextualQuery),
      queryNominatim(contextualQuery),
    ]);
    for (final batch in parallelBatches) {
      rawResults.addAll(batch);
    }

    // 2. If still empty, try shorter query variants (e.g. "punjab cash and carry").
    if (rawResults.isEmpty) {
      for (final v in variants) {
        if (v == contextualQuery) continue;
        rawResults.addAll(await queryPhoton(v));
        if (rawResults.isNotEmpty) break;
      }
    }

    // Include matching local fallback places so offline/rate-limited queries still work.
    if (rawResults.isEmpty) {
      final q = trimmed.toLowerCase();
      rawResults.addAll(
        fallbackPlaces.where(
          (p) =>
              p.title.toLowerCase().contains(q) ||
              p.subtitle.toLowerCase().contains(q),
        ),
      );
    }

    var ranked = LocationSearchHelper.rankFilterAndDedupe(
      raw: rawResults,
      biasCenter: center,
      maxRadiusKm: maxRadiusKm,
      searchAllPakistan: searchAllPakistan,
    );

    // 3. Auto-widen to all of Pakistan instead of showing a dead end.
    if (ranked.isEmpty && !searchAllPakistan && rawResults.isNotEmpty) {
      ranked = LocationSearchHelper.rankFilterAndDedupe(
        raw: rawResults,
        biasCenter: center,
        searchAllPakistan: true,
      );
    }

    _searchCache[cacheKey] = _CacheEntry(
      ranked,
      DateTime.now().add(_searchTtl),
    );
    return ranked;
  }

  Future<String> reverseGeocode(double lat, double lng) async {
    final key = '${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)}';
    final cached = _reverseCache[key];
    if (cached != null && cached.isValid) return cached.value;

    if (!_canSendNominatim()) return 'Current location';
    _lastNominatimRequestAt = DateTime.now();

    try {
      final uri = Uri.parse(
        '${AppConfig.nominatimBaseUrl}/reverse'
        '?lat=$lat&lon=$lng&format=json&addressdetails=1',
      );
      final response = await _client
          .get(
            uri,
            headers: const {'User-Agent': AppConfig.osmUserAgent},
          )
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final map = jsonDecode(response.body) as Map<String, dynamic>;
        final addr = (map['address'] as Map<String, dynamic>?) ?? const {};
        final parts = [
          addr['neighbourhood'] as String?,
          addr['suburb'] as String?,
          addr['city_district'] as String?,
          addr['city'] as String?,
        ].whereType<String>().where((s) => s.isNotEmpty).toList();
        final label = parts.isNotEmpty
            ? parts.take(3).join(', ')
            : ((map['display_name'] as String?) ?? '')
                .split(',')
                .take(2)
                .map((e) => e.trim())
                .join(', ');
        if (label.isNotEmpty) {
          _reverseCache[key] = _CacheEntry(
            label,
            DateTime.now().add(_reverseTtl),
          );
          return label;
        }
      }
    } catch (_) {}
    return 'Current location';
  }
}

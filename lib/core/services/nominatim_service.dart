import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.title,
    required this.subtitle,
    required this.lat,
    required this.lng,
  });

  final String title;
  final String subtitle;
  final double lat;
  final double lng;

  String get fullAddress => subtitle.isEmpty ? title : '$title, $subtitle';
}

/// Free OpenStreetMap Nominatim autocomplete + reverse geocoding service.
/// Includes curated Lahore demo places as fallback if offline or rate-limited.
class NominatimService {
  NominatimService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const List<PlaceSuggestion> fallbackPlaces = [
    PlaceSuggestion(
      title: 'Liberty Market',
      subtitle: 'Gulberg III, Lahore',
      lat: 31.5112,
      lng: 74.3435,
    ),
    PlaceSuggestion(
      title: 'Emporium Mall',
      subtitle: 'Johar Town, Lahore',
      lat: 31.4673,
      lng: 74.2662,
    ),
    PlaceSuggestion(
      title: 'Packages Mall',
      subtitle: 'Walton Road, Lahore',
      lat: 31.4712,
      lng: 74.3547,
    ),
    PlaceSuggestion(
      title: 'LUMS University',
      subtitle: 'DHA Phase 5, Lahore',
      lat: 31.4701,
      lng: 74.4095,
    ),
    PlaceSuggestion(
      title: 'Allama Iqbal Intl Airport',
      subtitle: 'Airport Road, Lahore',
      lat: 31.5216,
      lng: 74.4036,
    ),
    PlaceSuggestion(
      title: 'Badshahi Mosque',
      subtitle: 'Walled City, Lahore',
      lat: 31.5880,
      lng: 74.3109,
    ),
    PlaceSuggestion(
      title: 'FAST NUCES Lahore',
      subtitle: 'Faisal Town, Lahore',
      lat: 31.4815,
      lng: 74.3030,
    ),
    PlaceSuggestion(
      title: 'MM Alam Road',
      subtitle: 'Gulberg III, Lahore',
      lat: 31.5125,
      lng: 74.3514,
    ),
  ];

  Future<List<PlaceSuggestion>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return fallbackPlaces;

    final localMatches = fallbackPlaces
        .where(
          (p) =>
              p.title.toLowerCase().contains(trimmed.toLowerCase()) ||
              p.subtitle.toLowerCase().contains(trimmed.toLowerCase()),
        )
        .toList();

    try {
      final uri = Uri.parse(
        '${AppConfig.nominatimBaseUrl}/search'
        '?q=${Uri.encodeQueryComponent(trimmed)}'
        '&format=json&limit=6&addressdetails=1',
      );
      final response = await _client
          .get(
            uri,
            headers: const {'User-Agent': AppConfig.osmUserAgent},
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) {
        return localMatches.isNotEmpty ? localMatches : fallbackPlaces;
      }

      final decoded = jsonDecode(response.body) as List<dynamic>;
      final results = <PlaceSuggestion>[];
      for (final item in decoded) {
        final map = item as Map<String, dynamic>;
        final display = (map['display_name'] as String?) ?? '';
        final parts = display.split(',');
        final title = parts.isNotEmpty ? parts.first.trim() : display;
        final subtitle =
            parts.length > 1 ? parts.sublist(1, parts.length.clamp(1, 4)).join(',').trim() : '';
        final lat = double.tryParse((map['lat'] as String?) ?? '');
        final lng = double.tryParse((map['lon'] as String?) ?? '');
        if (lat != null && lng != null) {
          results.add(
            PlaceSuggestion(
              title: title,
              subtitle: subtitle,
              lat: lat,
              lng: lng,
            ),
          );
        }
      }
      if (results.isEmpty && localMatches.isNotEmpty) {
        return localMatches;
      }
      return results;
    } catch (_) {
      return localMatches.isNotEmpty ? localMatches : fallbackPlaces;
    }
  }

  Future<String> reverseGeocode(double lat, double lng) async {
    try {
      final uri = Uri.parse(
        '${AppConfig.nominatimBaseUrl}/reverse'
        '?lat=$lat&lon=$lng&format=json',
      );
      final response = await _client
          .get(
            uri,
            headers: const {'User-Agent': AppConfig.osmUserAgent},
          )
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final map = jsonDecode(response.body) as Map<String, dynamic>;
        final display = (map['display_name'] as String?) ?? '';
        if (display.isNotEmpty) {
          final parts = display.split(',');
          return parts.take(2).map((e) => e.trim()).join(', ');
        }
      }
    } catch (_) {}
    return 'Gulberg, Lahore';
  }
}

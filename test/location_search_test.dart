import 'dart:convert';

import 'package:fairgo/core/services/nominatim_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

void main() {
  const islamabadE11 = LatLng(33.6997, 72.9746);

  group('LocationSearchHelper', () {
    test('detects Pakistan sector notation', () {
      expect(LocationSearchHelper.looksLikePakistanSector('E-11'), isTrue);
      expect(LocationSearchHelper.looksLikePakistanSector('F-7 Markaz'), isTrue);
      expect(LocationSearchHelper.looksLikePakistanSector('G-13/4'), isTrue);
      expect(LocationSearchHelper.looksLikePakistanSector('Blue Area'), isTrue);
      expect(
        LocationSearchHelper.looksLikePakistanSector('Bahria Town Phase 4'),
        isTrue,
      );
      expect(LocationSearchHelper.looksLikePakistanSector('Pizza Hut'), isFalse);
    });

    test('appends current city context when missing', () {
      expect(
        LocationSearchHelper.buildContextualQuery(
          'F-7 Markaz',
          currentCity: 'Islamabad',
        ),
        'F-7 Markaz, Islamabad, Pakistan',
      );
      expect(
        LocationSearchHelper.buildContextualQuery(
          'Liberty Market Lahore',
          currentCity: 'Islamabad',
        ),
        'Liberty Market Lahore',
      );
    });

    test('Islamabad E-11 never ranks Lahore above nearby results and hides >60km', () {
      final raw = [
        const PlaceSuggestion(
          title: 'Centaurus Mall',
          subtitle: 'Lahore',
          lat: 31.5204,
          lng: 74.3587,
          city: 'Lahore',
        ),
        const PlaceSuggestion(
          title: 'Centaurus Mall',
          subtitle: 'F-8, Islamabad',
          lat: 33.7077,
          lng: 73.0498,
          city: 'Islamabad',
        ),
        const PlaceSuggestion(
          title: 'F-10 Markaz',
          subtitle: 'Islamabad',
          lat: 33.6914,
          lng: 73.0129,
          city: 'Islamabad',
        ),
      ];

      final filtered = LocationSearchHelper.rankFilterAndDedupe(
        raw: raw,
        biasCenter: islamabadE11,
        maxRadiusKm: 60.0,
      );

      expect(filtered.length, 2);
      expect(filtered.first.title, 'F-10 Markaz');
      expect(filtered.every((p) => p.city != 'Lahore'), isTrue);

      final allPk = LocationSearchHelper.rankFilterAndDedupe(
        raw: raw,
        biasCenter: islamabadE11,
        searchAllPakistan: true,
      );
      expect(allPk.length, 3);
      expect(allPk.last.city, 'Lahore');
    });

    test('deduplicates near-identical places within 250m', () {
      final raw = [
        const PlaceSuggestion(
          title: 'Blue Area',
          subtitle: 'Islamabad',
          lat: 33.7104,
          lng: 73.0604,
        ),
        const PlaceSuggestion(
          title: 'blue area',
          subtitle: 'Jinnah Ave, Islamabad',
          lat: 33.7106,
          lng: 73.0605,
        ),
      ];

      final res = LocationSearchHelper.rankFilterAndDedupe(
        raw: raw,
        biasCenter: islamabadE11,
      );
      expect(res.length, 1);
    });
  });

  group('NominatimService with mocked Photon response', () {
    test('uses Photon location bias and sorts nearest first', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.host, 'photon.komoot.io');
        expect(request.url.queryParameters['lat'], '33.6997');
        expect(request.url.queryParameters['lon'], '72.9746');
        return http.Response(
          jsonEncode({
            'features': [
              {
                'properties': {
                  'name': 'Mall Lahore',
                  'city': 'Lahore',
                  'countrycode': 'PK',
                },
                'geometry': {
                  'coordinates': [74.3587, 31.5204],
                },
              },
              {
                'properties': {
                  'name': 'E-11 Markaz',
                  'district': 'E-11',
                  'city': 'Islamabad',
                  'countrycode': 'PK',
                },
                'geometry': {
                  'coordinates': [72.9750, 33.7001],
                },
              },
            ],
          }),
          200,
        );
      });

      final service = NominatimService(client: mockClient);
      final results = await service.search(
        'E-11',
        biasCenter: islamabadE11,
        currentCity: 'Islamabad',
      );
      expect(results.length, 1);
      expect(results.first.title, 'E-11 Markaz');
      expect(results.first.distanceKm, lessThan(1.0));
    });
  });
}

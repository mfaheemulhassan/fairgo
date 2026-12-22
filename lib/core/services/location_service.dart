import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';

class LocationResult {
  const LocationResult({
    required this.point,
    required this.isFallback,
    this.message,
  });

  final LatLng point;
  final bool isFallback;
  final String? message;
}

class LocationService {
  const LocationService();

  /// Returns current GPS coordinates, gracefully falling back to Islamabad
  /// when permission is denied or browser geolocation is unavailable.
  Future<LocationResult> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(
          point: LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
          isFallback: true,
          message: 'Location service disabled — showing Islamabad.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const LocationResult(
          point: LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
          isFallback: true,
          message: 'Location permission denied — showing Islamabad.',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 6),
        ),
      );
      return LocationResult(
        point: LatLng(pos.latitude, pos.longitude),
        isFallback: false,
      );
    } catch (_) {
      return const LocationResult(
        point: LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
        isFallback: true,
        message: 'Could not read GPS — showing Islamabad.',
      );
    }
  }
}

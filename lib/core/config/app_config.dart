/// Application-wide configuration constants for FairGo.
///
/// All external APIs used here are free-tier / open APIs requiring no billing.
class AppConfig {
  const AppConfig._();

  static const String appName = 'FairGo';
  static const String appTagline = 'Your ride. Your fair price.';
  static const String defaultCurrency = 'PKR';
  static const String osmUserAgent = 'com.fairgo.app/1.0 (university-project)';

  /// OpenStreetMap tile URL template (no API key / no billing).
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Nominatim geocoding endpoint (free public OpenStreetMap API).
  static const String nominatimBaseUrl = 'https://nominatim.openstreetmap.org';

  /// OSRM public routing API endpoint (free demo server).
  static const String osrmBaseUrl = 'https://router.project-osrm.org';

  /// Default map center (Islamabad, Pakistan) when GPS is unavailable or denied.
  static const double defaultLat = 33.6844;
  static const double defaultLng = 73.0479;
  static const double defaultZoom = 14.0;

  /// Default pricing configuration (fallback if Firestore `config/pricing` is absent).
  static const double defaultBaseFarePkr = 80.0;
  static const double defaultPerKmPkr = 28.0;
  static const double defaultPerMinPkr = 4.0;
  static const double defaultMinFarePkr = 120.0;
  static const double defaultSurgeMultiplier = 1.0;
  static const double fareStepPkr = 20.0;

  /// Phone preview breakpoint for wide desktop web browsers.
  static const double phoneFrameBreakpoint = 520.0;
  static const double phoneFrameWidth = 390.0;
  static const double phoneFrameHeight = 844.0;

  /// Firestore collection names.
  static const String usersCollection = 'users';
  static const String driversCollection = 'drivers';
  static const String ridesCollection = 'rides';
  static const String offersSubcollection = 'offers';
  static const String messagesSubcollection = 'messages';
  static const String ratingsCollection = 'ratings';
  static const String savedPlacesCollection = 'savedPlaces';
  static const String sosEventsCollection = 'sosEvents';
  static const String configCollection = 'config';
  static const String pricingConfigDoc = 'pricing';
}

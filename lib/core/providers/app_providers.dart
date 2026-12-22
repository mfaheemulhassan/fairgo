import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/location_service.dart';
import '../services/nominatim_service.dart';
import '../services/osrm_service.dart';

class FirebaseReadyNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void setReady(bool value) => state = value;
}

/// Tracks whether Firebase initialized cleanly on startup.
final firebaseReadyProvider = NotifierProvider<FirebaseReadyNotifier, bool>(
  FirebaseReadyNotifier.new,
);

/// Theme mode (light / dark) persisted locally.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'fairgo_theme_mode';

  @override
  ThemeMode build() {
    _load();
    return ThemeMode.light;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key);
      if (saved == 'dark') state = ThemeMode.dark;
      if (saved == 'light') state = ThemeMode.light;
    } catch (_) {}
  }

  Future<void> toggle() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, next == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {}
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Locale (English / Urdu RTL) persisted locally.
class LocaleNotifier extends Notifier<Locale> {
  static const _key = 'fairgo_locale';

  @override
  Locale build() {
    _load();
    return const Locale('en');
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_key);
      if (code == 'ur' || code == 'en') {
        state = Locale(code!);
      }
    } catch (_) {}
  }

  Future<void> setLocale(Locale locale) async {
    state = locale;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, locale.languageCode);
    } catch (_) {}
  }

  Future<void> toggle() async {
    await setLocale(
      state.languageCode == 'ur' ? const Locale('en') : const Locale('ur'),
    );
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

class OnboardingSeenNotifier extends Notifier<bool> {
  static const _key = 'fairgo_onboarding_seen';

  @override
  bool build() => false;

  Future<void> markSeen() async {
    state = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
    } catch (_) {}
  }
}

final onboardingSeenProvider = NotifierProvider<OnboardingSeenNotifier, bool>(
  OnboardingSeenNotifier.new,
);

/// Admin/Debug-only Demo Simulator toggle. When enabled, requesting a ride
/// spawns 3 simulated driver offers and auto-progresses the accepted trip.
class DemoSimulatorNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle(bool value) => state = value;
}

final demoSimulatorProvider = NotifierProvider<DemoSimulatorNotifier, bool>(
  DemoSimulatorNotifier.new,
);

final locationServiceProvider = Provider<LocationService>(
  (ref) => const LocationService(),
);

final nominatimServiceProvider = Provider<NominatimService>(
  (ref) => NominatimService(),
);

final osrmServiceProvider = Provider<OsrmService>(
  (ref) => OsrmService(),
);

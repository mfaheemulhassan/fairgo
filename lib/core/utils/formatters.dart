import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class AppFormatters {
  const AppFormatters._();

  static final NumberFormat _pkrFormat = NumberFormat('#,##0', 'en_US');

  static String pkr(double amount) => 'PKR ${_pkrFormat.format(amount.round())}';

  static String distanceKm(double km) {
    if (km < 1.0) {
      return '${(km * 1000).round()} m';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  static String durationMin(double minutes) {
    final mins = minutes.round().clamp(1, 999);
    if (mins < 60) return '$mins min';
    final h = mins ~/ 60;
    final m = mins % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  static String rating(double value) => value.toStringAsFixed(1);
}

class AppHaptics {
  const AppHaptics._();

  static void light() {
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  static void medium() {
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  static void selection() {
    try {
      HapticFeedback.selectionClick();
    } catch (_) {}
  }
}

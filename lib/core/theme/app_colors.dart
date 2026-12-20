import 'package:flutter/material.dart';

/// FairGo brand color palette: deep green primary + amber accent.
class AppColors {
  const AppColors._();

  // Brand Core
  static const Color primary = Color(0xFF0F5C3E); // Deep Emerald Green
  static const Color primaryLight = Color(0xFF1E7E56);
  static const Color primaryDark = Color(0xFF093B27);
  static const Color primaryContainer = Color(0xFFD5F0E3);
  static const Color onPrimaryContainer = Color(0xFF06291B);

  // Accent
  static const Color accent = Color(0xFFF5A623); // Warm Amber
  static const Color accentLight = Color(0xFFFFCA61);
  static const Color accentDark = Color(0xFFC47D0E);
  static const Color accentContainer = Color(0xFFFFF0D1);
  static const Color onAccentContainer = Color(0xFF3E2400);

  // Semantic
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF0284C7);
  static const Color sos = Color(0xFFEF4444);

  // Light Surfaces
  static const Color lightBackground = Color(0xFFF6F8F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFECF1EE);
  static const Color lightBorder = Color(0xFFDDE5E0);
  static const Color lightTextPrimary = Color(0xFF111D17);
  static const Color lightTextSecondary = Color(0xFF52635A);
  static const Color lightTextMuted = Color(0xFF7D8E85);

  // Dark Surfaces
  static const Color darkBackground = Color(0xFF0B1410);
  static const Color darkSurface = Color(0xFF13201A);
  static const Color darkSurfaceVariant = Color(0xFF1B2E25);
  static const Color darkBorder = Color(0xFF283F34);
  static const Color darkTextPrimary = Color(0xFFF1F6F3);
  static const Color darkTextSecondary = Color(0xFFA7B8AE);
  static const Color darkTextMuted = Color(0xFF6F8479);
}

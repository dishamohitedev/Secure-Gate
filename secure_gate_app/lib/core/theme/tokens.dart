import 'package:flutter/material.dart';

class AppColors {
  // Brand Backgrounds
  static const Color darkBg = Color(0xFF070B14);
  static const Color darkSurface = Color(0xFF0F172A);
  static const Color darkCard = Color(0xFF131D31);
  static const Color darkBorder = Color(0xFF1E293B);

  static const Color lightBg = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);

  // Brand Accents
  static const Color primary = Color(0xFF38BDF8); // Sky blue
  static const Color primaryDark = Color(0xFF0284C7);
  static const Color secondary = Color(0xFF818CF8); // Indigo

  // Role Accents
  // Guard: Emerald / Teal
  static const Color guardPrimary = Color(0xFF10B981);
  static const Color guardGradientStart = Color(0xFF34D399);
  static const Color guardGradientEnd = Color(0xFF059669);

  // Resident: Cyan / Sky / Blue
  static const Color residentPrimary = Color(0xFF0EA5E9);
  static const Color residentGradientStart = Color(0xFF38BDF8);
  static const Color residentGradientEnd = Color(0xFF0284C7);

  // Admin: Purple / Violet / Amber
  static const Color adminPrimary = Color(0xFF8B5CF6);
  static const Color adminGradientStart = Color(0xFFA78BFA);
  static const Color adminGradientEnd = Color(0xFF7C3AED);

  // Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Text Colors
  static const Color textLightPrimary = Color(0xFF0F172A);
  static const Color textLightSecondary = Color(0xFF64748B);
  static const Color textDarkPrimary = Color(0xFFF8FAFC);
  static const Color textDarkSecondary = Color(0xFF94A3B8);

  // Gradients
  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFFA0E9FF), Color(0xFF4F9EFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient guardGradient = LinearGradient(
    colors: [guardGradientStart, guardGradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient residentGradient = LinearGradient(
    colors: [residentGradientStart, residentGradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient adminGradient = LinearGradient(
    colors: [adminGradientStart, adminGradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppRadii {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double pill = 999.0;
}

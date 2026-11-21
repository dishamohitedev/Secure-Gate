import 'package:flutter/material.dart';

class AppColors {
  // Brand Backgrounds - Deep Emerald / Teal themed
  static const Color darkBg = Color(0xFF061412); // Deep rich black-teal
  static const Color darkSurface = Color(0xFF0A1E1B); 
  static const Color darkCard = Color(0xFF0D2522); // Teal glass card dark
  static const Color darkBorder = Color(0xFF143833);

  static const Color lightBg = Color(0xFFF1F6F5); // Soft mint tinted white
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFD5E5E2);

  // Brand Accents - Emerald / Neon Cyan / Mint
  static const Color primary = Color(0xFF00E5BE); // Vibrant neon teal
  static const Color primaryDark = Color(0xFF0D9488);
  static const Color secondary = Color(0xFF14B8A6);

  // Role Accents
  static const Color guardPrimary = Color(0xFF00E5BE);
  static const Color guardGradientStart = Color(0xFF00F5C4);
  static const Color guardGradientEnd = Color(0xFF0D9488);

  static const Color residentPrimary = Color(0xFF0EA5E9);
  static const Color residentGradientStart = Color(0xFF38BDF8);
  static const Color residentGradientEnd = Color(0xFF0284C7);

  static const Color adminPrimary = Color(0xFF8B5CF6);
  static const Color adminGradientStart = Color(0xFFA78BFA);
  static const Color adminGradientEnd = Color(0xFF7C3AED);

  // Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF00E5BE);

  // Text Colors
  static const Color textLightPrimary = Color(0xFF0A1E1B);
  static const Color textLightSecondary = Color(0xFF5B7873);
  static const Color textDarkPrimary = Color(0xFFF0FDF4);
  static const Color textDarkSecondary = Color(0xFF7EA7A0);

  // Gradients
  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF00F5C4), Color(0xFF0D9488)],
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
  static const double md = 14.0;
  static const double lg = 18.0;
  static const double xl = 26.0;
  static const double pill = 999.0;
}

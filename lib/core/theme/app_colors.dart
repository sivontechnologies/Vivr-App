import 'package:flutter/material.dart';

class AppColors {
  // Brand (Warm Velvet Plum-Indigo — luminous, not pitch-black)
  static const Color obsidian = Color(0xFF161322);
  static const Color obsidianLight = Color(0xFF1E1A2E);
  static const Color obsidianCard = Color(0xFF241F36);

  // Gradient & Royal Accents
  static const Color champagneGold = Color(0xFFE5C585);
  static const Color champagneGoldDeep = Color(0xFFC9A258);
  static const Color roseGold = Color(0xFFFF968A);
  static const Color electricViolet = Color(0xFFC679E3);
  static const Color accentPink = Color(0xFFE879A0);
  static const Color accentMid = Color(0xFFDC7FC2);

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFC4BFE0);
  static const Color textMuted = Color(0xFF938CB5);

  // Glass
  static const Color glassBorder = Color(0x29FFFFFF);     // rgba(255,255,255,0.16)
  static const Color glassFill = Color(0x14FFFFFF);       // rgba(255,255,255,0.08)
  static const Color glassSpotlight = Color(0x12FFFFFF);  // rgba(255,255,255,0.07)
  static const Color glassHover = Color(0x33FFFFFF);      // rgba(255,255,255,0.20)
  static const Color tabBarBg = Color(0xE61B172A);        // #1B172A @ 90% opacity

  // Status
  static const Color success = Color(0xFF4ADE80);
  static const Color error = Color(0xFFEF4444);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [roseGold, accentMid, electricViolet],
  );

  static const LinearGradient primaryGradientHorizontal = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [roseGold, electricViolet],
  );

  static const RadialGradient auraRose = RadialGradient(
    colors: [Color(0x3DFF968A), Colors.transparent],
  );

  static const RadialGradient auraViolet = RadialGradient(
    colors: [Color(0x3DC679E3), Colors.transparent],
  );
}

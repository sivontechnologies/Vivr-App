import 'package:flutter/material.dart';

class AppColors {
  // Brand
  static const Color obsidian = Color(0xFF0B0B0F);
  static const Color obsidianLight = Color(0xFF0F0F15);
  static const Color obsidianCard = Color(0xFF14141A);

  // Gradient
  static const Color roseGold = Color(0xFFFF968A);
  static const Color electricViolet = Color(0xFFC679E3);
  static const Color accentPink = Color(0xFFE879A0);
  static const Color accentMid = Color(0xFFDC7FC2);

  // Text
  static const Color textPrimary = Color(0xFFF8F8FF);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color textMuted = Color(0xFF6B7280);

  // Glass
  static const Color glassBorder = Color(0x14FFFFFF);     // rgba(255,255,255,0.08)
  static const Color glassFill = Color(0x0AFFFFFF);       // rgba(255,255,255,0.04)
  static const Color glassSpotlight = Color(0x09FFFFFF);  // rgba(255,255,255,0.035)
  static const Color glassHover = Color(0x26FFFFFF);      // rgba(255,255,255,0.15)
  static const Color tabBarBg = Color(0xD9111117);        // #111117 @ 85% opacity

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
    colors: [Color(0x2EFF968A), Colors.transparent],
  );

  static const RadialGradient auraViolet = RadialGradient(
    colors: [Color(0x2EC679E3), Colors.transparent],
  );
}

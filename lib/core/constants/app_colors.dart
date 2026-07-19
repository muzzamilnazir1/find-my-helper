import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ─── Brand (Demo ke exact colors) ────────────────────────────────────
  static const Color primary       = Color(0xFF00A859); // Demo green
  static const Color primaryDark   = Color(0xFF008747);
  static const Color primaryLight  = Color(0xFFD4F4E7); // Light mint circle bg
  static const Color secondary     = Color(0xFF00A859);
  static const Color accent        = Color(0xFFF59E0B);

  // Gradient stops for headers/banners
  static const Color gradientStart = Color(0xFF00A859);
  static const Color gradientEnd   = Color(0xFF009250);

  // Portal tints
  static const Color userTint      = Color(0xFFD4F4E7);
  static const Color helperTint    = Color(0xFFD4F4E7);

  // ─── AI assistant ───────────────────────────────────────────────────
  static const Color aiPurple      = Color(0xFF7C3AED);
  static const Color aiBubbleBg    = Color(0xFFF3E8FF);

  // ─── Text ───────────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint      = Color(0xFF9CA3AF);

  // ─── Status ─────────────────────────────────────────────────────────
  static const Color success       = Color(0xFF00A859);
  static const Color warning       = Color(0xFFF59E0B);
  static const Color error         = Color(0xFFEF4444);
  static const Color info          = Color(0xFF3B82F6);

  // ─── Availability ───────────────────────────────────────────────────
  static const Color available     = Color(0xFF00A859);
  static const Color unavailable   = Color(0xFFEF4444);
  static const Color busy          = Color(0xFFF59E0B);

  // ─── Surfaces (Demo ka background) ──────────────────────────────────
  static const Color lightBg       = Color(0xFFF6F7FB); // Demo bg
  static const Color lightSurface  = Color(0xFFFFFFFF);
  static const Color lightBorder   = Color(0xFFE5E7EB);

  // ─── Surfaces (dark) ────────────────────────────────────────────────
  static const Color darkBg        = Color(0xFF0F1A17);
  static const Color darkSurface   = Color(0xFF1A2825);
  static const Color darkBorder    = Color(0xFF2D3F3A);

  // ─── Rating ─────────────────────────────────────────────────────────
  static const Color starFilled    = Color(0xFFFBBF24);
  static const Color starEmpty     = Color(0xFFD1D5DB);

  // ─── Category chip colors ───────────────────────────────────────────
  static const List<Color> categoryColors = [
    Color(0xFFD4F4E7),
    Color(0xFFE0F2FE),
    Color(0xFFFEF3C7),
    Color(0xFFFFE4E6),
    Color(0xFFEDE9FE),
    Color(0xFFDCFCE7),
  ];
  static const List<Color> categoryIconColors = [
    Color(0xFF00A859),
    Color(0xFF0EA5E9),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF7C3AED),
    Color(0xFF16A34A),
  ];
}

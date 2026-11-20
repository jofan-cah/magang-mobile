// ─── SHARED DESIGN TOKENS ────────────────────────────────────────────────────
// Premium Admin Dashboard — Crimson Red Theme
// Used across Dashboard, Attendance, Reports, Profile, and Nav screens.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

class AppColors {
  // Primary Palette
  static const primary        = Color(0xFFDC2626);
  static const primaryDark    = Color(0xFF991B1B);
  static const primaryDeep    = Color(0xFF7F1D1D);
  static const primaryLight   = Color(0xFFEF4444);
  static const primaryFixed   = Color(0xFFFEE2E2);
  static const primaryFixedDim = Color(0xFFFECACA);

  // Background & Surface
  static const background     = Color(0xFFF1F5F9);
  static const surface        = Color(0xFFFFFFFF);
  static const surfaceVariant = Color(0xFFF8FAFC);
  static const card           = Color(0xFFFFFFFF);

  // Text
  static const onSurface      = Color(0xFF0F172A);
  static const onSurfaceVar   = Color(0xFF64748B);
  static const onSurfaceMuted = Color(0xFF94A3B8);

  // Semantic
  static const success        = Color(0xFF16A34A);
  static const successDark    = Color(0xFF15803D);
  static const successBg      = Color(0xFFDCFCE7);
  static const warning        = Color(0xFFD97706);
  static const warningBg      = Color(0xFFFEF3C7);
  static const error          = Color(0xFFDC2626);
  static const errorBg        = Color(0xFFFEE2E2);
  static const info           = Color(0xFF2563EB);
  static const infoBg         = Color(0xFFDBEAFE);
  static const purple         = Color(0xFF7C3AED);
  static const purpleBg       = Color(0xFFEDE9FE);

  // Outline
  static const outline        = Color(0xFF94A3B8);
  static const outlineVariant = Color(0xFFE2E8F0);
  static const divider        = Color(0xFFF1F5F9);

  // Gradients
  static const gradientHeader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEF4444), Color(0xFFDC2626), Color(0xFF991B1B)],
    stops: [0.0, 0.5, 1.0],
  );

  static const gradientCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEF4444), Color(0xFF991B1B)],
  );
}

class AppRadius {
  static const xs   = 8.0;
  static const sm   = 12.0;
  static const md   = 16.0;
  static const lg   = 20.0;
  static const xl   = 24.0;
  static const xxl  = 32.0;
}

class AppShadow {
  static List<BoxShadow> card = [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.06),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> elevated = [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.10),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> primary = [
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.28),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
}

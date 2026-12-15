import 'package:flutter/material.dart';

class AppColors {
  // Exact palette from redesign brief
  static const background = Color(0xFFFFF8EF);
  static const surface = Color(0xFFFFFCF7);
  static const surfaceElevated = Color(0xFFFFFFFF);
  static const text = Color(0xFF38251D);
  static const textMuted = Color(0xFF877564);
  static const textHint = Color(0xFFA89A90);
  static const line = Color(0xFFEDE4D8);
  static const accent = Color(0xFFC76545);
  static const accentSoft = Color(0xFFE47759);
  static const coral = accent; // compatibility with existing code
  static const success = Color(0xFF5A8A6A);
  static const warning = Color(0xFFC49A4A);
  static const error = Color(0xFFD45C4A);

  static const progressBg = Color(0xFFF3E6D8);
  static const cardShadow = Color(0x1A38251D);

  // Dark (kept for compatibility)
  static const darkBackground = Color(0xFF1A1614);
  static const darkSurface = Color(0xFF262220);
  static const darkSurfaceElevated = Color(0xFF322C2A);
  static const darkText = Color(0xFFF7F2ED);
  static const darkTextMuted = Color(0xFFC9BFB6);
  static const darkTextHint = Color(0xFFA39890);
  static const darkLine = Color(0xFF3E3632);
}

class AppRadius {
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 22.0;
  static const xl = 28.0;
  static const card = 24.0;
}

class AppShadows {
  static final subtle = [
    BoxShadow(
      color: AppColors.cardShadow,
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
  static final card = [
    BoxShadow(
      color: AppColors.cardShadow,
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
}

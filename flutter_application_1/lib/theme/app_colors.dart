import 'package:flutter/material.dart';

class AppColors {
  // Более чистый и насыщенный тёплый фон
  static const background = Color(0xFFFAF7F4);
  static const surface = Color(0xFFFFFCF9);
  static const surfaceElevated = Color(0xFFFFFFFF);
  static const text = Color(0xFF1C1614);
  static const textMuted = Color(0xFF6B5E56);
  static const textHint = Color(0xFF9A8C84);
  static const line = Color(0xFFE8E0D8);
  static const accent = Color(0xFFE07A5F);
  static const accentHover = Color(0xFFC96A50);
  static const success = Color(0xFF5A8A6A);
  static const warning = Color(0xFFC49A4A);
  static const error = Color(0xFFD45C4A);

  static const coral = accent;
  static const backgroundWarm = background;
  static const iconMuted = textHint;

  // Dark palette (чуть более тёплый и глубокий)
  static const darkBackground = Color(0xFF1A1614);
  static const darkSurface = Color(0xFF262220);
  static const darkSurfaceElevated = Color(0xFF322C2A);
  static const darkText = Color(0xFFF7F2ED);
  static const darkTextMuted = Color(0xFFC9BFB6);
  static const darkTextHint = Color(0xFFA39890);
  static const darkLine = Color(0xFF3E3632);
}

class AppRadius {
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 28.0;
}

class AppShadows {
  static final subtle = [
    BoxShadow(
      color: const Color(0xFF1C1614).withValues(alpha: 0.05),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
  ];
  static final card = [
    BoxShadow(
      color: const Color(0xFF1C1614).withValues(alpha: 0.07),
      blurRadius: 20,
      offset: const Offset(0, 6),
    ),
  ];
  static final floating = [
    BoxShadow(
      color: const Color(0xFF1C1614).withValues(alpha: 0.12),
      blurRadius: 36,
      offset: const Offset(0, 12),
    ),
  ];
}

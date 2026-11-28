import 'package:flutter/material.dart';

class AppColors {
  // Slightly stronger contrast so elements don't wash out
  static const background = Color(0xFFF3EEE8);
  static const surface = Color(0xFFFAF7F4);
  static const surfaceElevated = Color(0xFFFFFFFF);
  static const text = Color(0xFF1F1A17);
  static const textMuted = Color(0xFF5C534C);
  static const textHint = Color(0xFF8A817A);
  static const line = Color(0xFFD9D0C7);
  static const accent = Color(0xFFE07A6A);
  static const accentHover = Color(0xFFC96A5C);
  static const success = Color(0xFF4E7A5E);
  static const warning = Color(0xFFB08A3E);
  static const error = Color(0xFFC45C4A);

  static const coral = accent;
  static const teal = accent;
  static const backgroundWarm = background;
  static const iconMuted = textHint;

  // Dark palette
  static const darkBackground = Color(0xFF1C1917);
  static const darkSurface = Color(0xFF292524);
  static const darkSurfaceElevated = Color(0xFF3A342F);
  static const darkText = Color(0xFFF5F0EB);
  static const darkTextMuted = Color(0xFFC4BBB3);
  static const darkTextHint = Color(0xFF9C948C);
  static const darkLine = Color(0xFF3F3833);
}

class AppRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
}

class AppShadows {
  static final subtle = [
    BoxShadow(
      color: const Color(0xFF1C1C1A).withValues(alpha: 0.06),
      blurRadius: 8,
      offset: const Offset(0, 1),
    ),
  ];
  static final card = [
    BoxShadow(
      color: const Color(0xFF1C1C1A).withValues(alpha: 0.08),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
  static final floating = [
    BoxShadow(
      color: const Color(0xFF1C1C1A).withValues(alpha: 0.12),
      blurRadius: 40,
      offset: const Offset(0, 16),
    ),
  ];
}

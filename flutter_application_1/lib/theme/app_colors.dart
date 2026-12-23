import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF302B40);
  static const surface = Color(0xFF3D3652);
  static const surfaceElevated = Color(0xFF494060);
  static const text = Color(0xFFFFF6ED);
  static const textMuted = Color(0xFFD9C8E8);
  static const textHint = Color(0xFFC7B8DA);
  static const line = Color(0xFF615475);
  static const accent = Color(0xFFFC8532);
  static const accentSoft = Color(0xFFCAACE0);
  static const coral = accent; // compatibility with existing code
  static const success = Color(0xFF82E2BF);
  static const warning = Color(0xFFFFC46B);
  static const error = Color(0xFFFF969F);

  static const progressBg = Color(0xFF584C70);
  static const cardShadow = Color(0x33201936);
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

extension ClubTheme on BuildContext {
  ClubPalette get club => ClubPalette(Theme.of(this));
}

class ClubPalette {
  const ClubPalette(this.theme);
  final ThemeData theme;
  bool get dark => theme.brightness == Brightness.dark;
  Color get background => theme.scaffoldBackgroundColor;
  Color get surface => theme.colorScheme.surface;
  Color get surfaceElevated => theme.colorScheme.surfaceContainerHighest;
  Color get text => theme.colorScheme.onSurface;
  Color get textMuted => theme.colorScheme.onSurfaceVariant;
  Color get textHint => dark ? AppColors.textHint : const Color(0xff71657e);
  Color get line => theme.colorScheme.outlineVariant;
  Color get accent => theme.colorScheme.primary;
  Color get accentSoft => theme.colorScheme.secondary;
  Color get success => dark ? AppColors.success : const Color(0xff12684e);
  Color get warning => dark ? AppColors.warning : const Color(0xff96540a);
  Color get error => theme.colorScheme.error;
  Color get progressBg => dark ? AppColors.progressBg : const Color(0xffe6daee);
}

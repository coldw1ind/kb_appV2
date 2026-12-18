import 'liquid.dart';
import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get dark => _build(true);
  static ThemeData get light => _build(false);

  static ThemeData _build(bool dark) {
    final bg = dark ? AppColors.background : const Color(0xfff8f2fc);
    final panel = dark ? AppColors.surface : const Color(0xfffffbff);
    final ink = dark ? AppColors.text : AppColors.background;
    final muted = dark ? AppColors.textMuted : const Color(0xff635472);
    final line = dark ? AppColors.line : const Color(0xffdfcfea);
    final accent = dark ? AppColors.accent : const Color(0xffa54100);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.accentSoft,
          brightness: dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: accent,
          onPrimary: dark ? bg : Colors.white,
          secondary: dark ? AppColors.accentSoft : const Color(0xff674589),
          secondaryContainer: AppColors.accentSoft,
          onSecondaryContainer: AppColors.background,
          surface: panel,
          onSurface: ink,
          onSurfaceVariant: muted,
          outline: line,
          outlineVariant: line,
          surfaceContainerHighest: dark
              ? AppColors.surfaceElevated
              : const Color(0xfff1e7fa),
          error: dark ? AppColors.error : const Color(0xffb62049),
        );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final pill =
        ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.background,
          minimumSize: const Size(64, 48),
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          shape: const StadiumBorder(),
        ).copyWith(
          backgroundBuilder: liquidSurface,
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        );
    OutlineInputBorder edge(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide(color: c, width: 1.4),
    );
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      dividerColor: line,
      textTheme: base.textTheme
          .apply(bodyColor: ink, displayColor: ink)
          .copyWith(
            titleLarge: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -.6,
              color: ink,
            ),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 23,
          letterSpacing: -.7,
          fontWeight: FontWeight.w800,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: panel,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: line),
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: pill),
      filledButtonTheme: FilledButtonThemeData(style: pill),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.secondary,
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: scheme.secondary),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: panel,
        prefixIconColor: scheme.secondary,
        enabledBorder: edge(line),
        border: edge(line),
        focusedBorder: edge(accent),
        hintStyle: TextStyle(color: muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: panel,
        selectedColor: AppColors.accentSoft,
        checkmarkColor: AppColors.background,
        shape: const StadiumBorder(),
        side: BorderSide(color: line),
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.background
                : ink,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: panel,
        showDragHandle: true,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.accentSoft,
        contentTextStyle: TextStyle(
          color: AppColors.background,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
      ),
    );
  }
}

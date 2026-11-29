import 'package:flutter/material.dart';

/// Simple in-memory theme switcher for the admin panel.
class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final instance = ThemeController._();

  ThemeMode mode = ThemeMode.system;

  void setMode(ThemeMode value) {
    if (mode == value) return;
    mode = value;
    notifyListeners();
  }
}

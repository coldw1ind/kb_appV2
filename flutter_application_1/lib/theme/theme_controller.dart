import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final instance = ThemeController._();
  static const _key = 'contact_bar.dark_theme';
  ThemeMode _mode = ThemeMode.dark;
  ThemeMode get mode => _mode;
  SharedPreferences? _preferences;

  Future<void> restore() async {
    try {
      final preferences = _preferences = await SharedPreferences.getInstance();
      _mode = (preferences.getBool(_key) ?? true)
          ? ThemeMode.dark
          : ThemeMode.light;
      notifyListeners();
    } catch (e) {
      // Switching still works if browser storage is disabled.
      debugPrint('Не удалось прочитать тему: $e');
    }
  }

  Future<void> setMode(ThemeMode value) async {
    if (_mode == value) return;
    _mode = value;
    notifyListeners();
    try {
      await _preferences?.setBool(_key, value == ThemeMode.dark);
    } catch (e) {
      debugPrint('Не удалось сохранить тему: $e');
    }
  }

  void toggle() =>
      setMode(_mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
}

class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return IconButton(
      tooltip: dark ? 'Включить светлую тему' : 'Включить тёмную тему',
      onPressed: ThemeController.instance.toggle,
      color: dark ? const Color(0xffffb274) : theme.colorScheme.primary,
      icon: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        child: Icon(
          dark ? LucideIcons.sun : LucideIcons.moon,
          key: ValueKey(dark),
          size: 20,
        ),
      ),
    );
  }
}

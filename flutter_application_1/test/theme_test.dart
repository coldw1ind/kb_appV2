import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/admin_main.dart';
import 'package:flutter_application_1/knowledge/workspace.dart';
import 'package:flutter_application_1/theme/app_colors.dart';
import 'package:flutter_application_1/theme/app_theme.dart';
import 'package:flutter_application_1/theme/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'knowledge_test.dart' show sample;

void main() {
  final controller = ThemeController.instance;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await controller.restore();
  });
  tearDown(() => controller.setMode(ThemeMode.dark));

  testWidgets('Admin login retains input and saves the chosen theme', (
    t,
  ) async {
    await t.pumpWidget(const AdminApp());
    await t.pumpAndSettle();
    expect(controller.mode, ThemeMode.dark);
    await t.enterText(find.byType(TextField).first, 'manager');
    await t.tap(find.byTooltip('Включить светлую тему'));
    await t.pumpAndSettle();
    expect(controller.mode, ThemeMode.light);
    expect(find.text('manager'), findsOneWidget);
    expect(
      Theme.of(t.element(find.byType(TextField).first)).brightness,
      Brightness.light,
    );
    await controller.restore();
    expect(controller.mode, ThemeMode.light);
    await t.pumpWidget(const SizedBox.shrink());
  });

  for (final desktop in [false, true]) {
    testWidgets('Knowledge theme preserves the filter (desktop=$desktop)', (
      t,
    ) async {
      final store = sample();
      addTearDown(store.dispose);
      await t.binding.setSurfaceSize(
        desktop ? const Size(1280, 800) : const Size(375, 810),
      );
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) => MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: controller.mode,
            home: KnowledgeSpace(desktop: desktop, store: store),
          ),
        ),
      );
      await t.pumpAndSettle();
      ThemeData activeTheme() =>
          Theme.of(t.element(find.byType(TextField).first));
      expect(activeTheme().scaffoldBackgroundColor, AppColors.background);
      expect(activeTheme().colorScheme.surface, AppColors.surface);
      await t.enterText(find.byType(TextField).first, 'банкет');
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Включить светлую тему'));
      await t.pumpAndSettle();
      expect(activeTheme().brightness, Brightness.light);
      expect(activeTheme().colorScheme.surface, Colors.white);
      expect(find.text('банкет'), findsOneWidget);
      await t.tap(find.byTooltip('Включить тёмную тему'));
      await t.pumpAndSettle();
      expect(activeTheme().brightness, Brightness.dark);
      expect(find.text('банкет'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/screens/calendar/shift_time_dialog.dart';
import 'package:flutter_application_1/theme/app_theme.dart';

void main() {
  testWidgets('Shift dialog accepts edits or cancels on narrow screens', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    Map<String, String>? result;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showDialog<Map<String, String>>(
                  context: context,
                  builder: (_) => const ShiftTimeDialog(initialStart: '09:00'),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    for (final save in [true, false]) {
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      expect(find.text('09:00'), findsOneWidget);
      await t.enterText(find.byType(TextField).last, '19:30');
      final press = await t.startGesture(
        t.getCenter(find.text(save ? 'Поставить' : 'Отмена')),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 80));
      await press.up();
      await t.pumpAndSettle();
      expect(result, save ? {'start': '09:00', 'end': '19:30'} : null);
    }
  });
}

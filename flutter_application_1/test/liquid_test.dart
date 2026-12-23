import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/theme/app_theme.dart';
import 'package:flutter_application_1/theme/liquid.dart';
import 'package:flutter_application_1/screens/calendar/month_or_week.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'Liquid button handles press, release and cancellation with reduced motion = $reduced',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () => taps++,
                    child: const Text('Войти'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final button = find.byType(FilledButton);
        final center = tester.getCenter(button);
        final gesture = await tester.startGesture(center);
        await tester.pump();
        final surface = tester.widget<AnimatedContainer>(
          find
              .descendant(
                of: find.byType(LiquidPill),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        expect(surface.duration == Duration.zero, reduced);
        expect(surface.transform!.entry(1, 1), lessThan(1));
        await gesture.cancel();
        await tester.pumpAndSettle();
        expect(taps, 0);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(taps, 1);
        expect(tester.getCenter(button), center);
      },
    );
  }

  testWidgets('Calendar selection slides and can switch back', (t) async {
    bool month = true;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, change) => CalendarChange(
              isMonthView: month,
              onViewChanged: (v) => change(() => month = v),
            ),
          ),
        ),
      ),
    );
    final highlight = find.byType(LiquidPill);
    final start = t.getCenter(highlight).dx;
    await t.tap(find.text('Неделя'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 90));
    expect(
      t.getCenter(highlight).dx,
      inExclusiveRange(start, t.getCenter(find.text('Неделя')).dx),
    );
    await t.pumpAndSettle();
    expect(month, isFalse);
    await t.tap(find.text('Месяц'));
    await t.pumpAndSettle();
    expect(t.getCenter(highlight).dx, closeTo(start, .1));
  });
}

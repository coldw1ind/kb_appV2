import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/navigation_table.dart';

void main() {
  testWidgets('Indicator glides, retargets and respects reduced motion', (
    t,
  ) async {
    int index = 0;
    bool reduced = false;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: StatefulBuilder(
            builder: (context, update) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: RollingNavigationBar(
                index: index,
                onSelected: (i) => update(() => index = i),
              ),
            ),
          ),
        ),
      ),
    );
    double x() =>
        t.getCenter(find.byKey(const ValueKey('rolling-indicator'))).dx;
    final initial = x();
    await t.tap(find.text('Команда'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 130));
    final middle = x();
    expect(
      middle,
      inExclusiveRange(initial, t.getCenter(find.text('Команда')).dx),
    );
    await t.tap(find.text('Смены'));
    await t.pump();
    expect(x(), closeTo(middle, .1));
    await t.pumpAndSettle();
    expect(x(), closeTo(t.getCenter(find.text('Смены')).dx, .1));
    reduced = true;
    await t.tap(find.text('Успехи'));
    await t.pump();
    await t.pump();
    expect(x(), closeTo(t.getCenter(find.text('Успехи')).dx, .1));
  });
}

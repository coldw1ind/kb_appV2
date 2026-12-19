import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_application_1/screens/admin/schedule_grid_screen.dart';
import 'package:flutter_application_1/screens/home_panel/home_screen.dart';
import 'package:flutter_application_1/widgets/menu_price.dart';
import 'package:flutter_application_1/api/auth_state.dart';
import 'package:flutter_application_1/theme/app_theme.dart';

void main() {
  test('Price always has one currency symbol', () {
    expect(menuPrice('350 ₽'), '350 ₽');
    expect(menuPrice(350), '350 ₽');
    expect(menuPrice(null), '');
  });
  for (final grid in [false, true]) {
    testWidgets(
      grid
          ? 'All months available without period'
          : 'Pinned bell and poll selection',
      (t) async {
        AuthState.id = 1;
        addTearDown(AuthState.clear);
        await t.binding.setSurfaceSize(
          grid ? const Size(1024, 710) : const Size(375, 710),
        );
        addTearDown(() => t.binding.setSurfaceSize(null));
        await http.runWithClient(
          () async {
            await t.pumpWidget(
              MaterialApp(
                theme: AppTheme.dark,
                home: grid ? const ScheduleGridScreen() : const HomeScreen(),
              ),
            );
            await t.pumpAndSettle();
            if (grid) {
              expect(find.text('Только просмотр'), findsOneWidget);
              await t.tap(find.byTooltip('Выбрать месяц'));
              await t.pumpAndSettle();
              expect(
                find.byType(PopupMenuItem<DateTime>, skipOffstage: false),
                findsNWidgets(12),
              );
            } else {
              final bell = find.byTooltip('Уведомления');
              final pos = t.getCenter(bell);
              await t.drag(find.byType(ListView), const Offset(0, -550));
              await t.pumpAndSettle();
              expect(t.getCenter(bell), pos);
              expect(find.text('Пройден'), findsOneWidget);
              await t.tap(find.text('B'));
              await t.pumpAndSettle();
              expect(
                t.widget<ListTile>(find.widgetWithText(ListTile, 'B')).selected,
                isTrue,
              );
              expect(find.byType(SnackBar), findsNothing);
            }
          },
          () => MockClient((req) async {
            final data = switch (req.url.path) {
              '/employees' => {
                'employees': [
                  {'id': 1, 'username': 'Alex'},
                ],
              },
              '/news' => {
                'posts': [
                  {
                    'id': 1,
                    'title': 'Quiz',
                    'body': 'Text',
                    'poll_question': 'Q',
                    'poll_options': 'A|B',
                    'choice': 0,
                  },
                ],
              },
              '/me/tests' => {
                'tests': [
                  {'id': 1, 'title': 'Demo', 'section_id': 1, 'passed': true},
                ],
              },
              _ => {},
            };
            return http.Response(jsonEncode(data), 200);
          }),
        );
      },
    );
  }
}

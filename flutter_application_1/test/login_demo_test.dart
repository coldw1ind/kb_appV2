import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/screens/reglog_panel/login_screen.dart';

void main() {
  testWidgets('Login controls match the artwork', (tester) async {
    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    expect(find.text('Создать аккаунт'), findsNothing);
    await tester.tap(find.byType(TextField).first);
    await tester.enterText(find.byType(TextField).last, 'example');
    await tester.tap(find.byTooltip('Показать пароль'));
    await tester.pump();
    expect(find.byTooltip('Скрыть пароль'), findsOneWidget);
    await tester.tap(find.text('Войти'));
    await tester.pump();
    expect(find.text('Заполните поля'), findsOneWidget);
  });
}

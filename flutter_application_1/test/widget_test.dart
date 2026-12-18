import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/screens/reglog_panel/login_screen.dart';

void main() {
  testWidgets('Startup waits for the login artwork', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.runAsync(() async {
      await precacheImage(
        LoginScreen.artwork,
        tester.element(find.byType(StartupScreen)),
      );
    });
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}

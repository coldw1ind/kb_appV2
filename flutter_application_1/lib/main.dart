import 'theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/screens/reglog_panel/login_screen.dart';
import 'package:flutter_application_1/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeController.instance.restore();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Контакт Бар Академия',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeController.instance.mode,
        builder: (context, child) => ColoredBox(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xff241f32)
              : const Color(0xffeee6f6),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: child,
            ),
          ),
        ),
        home: const StartupScreen(),
      ),
    );
  }
}

class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key});
  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  Future<void>? ready;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ready ??= precacheImage(
      LoginScreen.artwork,
      context,
      size: const Size(354, 684),
    ).timeout(const Duration(seconds: 8), onTimeout: () {});
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: ready,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done) {
        return const LoginScreen();
      }
      return ColoredBox(
        color: const Color(0xff302b40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: AspectRatio(
              aspectRatio: 402 / 874,
              child: FittedBox(
                child: SizedBox(
                  width: 402,
                  height: 874,
                  child: Stack(
                    children: [
                      Image.asset(
                        'assets/splash.png',
                        width: 402,
                        height: 874,
                        excludeFromSemantics: true,
                      ),
                      const Positioned(
                        left: 66,
                        top: 666,
                        width: 270,
                        height: 23,
                        child: ClipRRect(
                          borderRadius: BorderRadius.all(Radius.circular(14)),
                          child: LinearProgressIndicator(
                            semanticsLabel: 'Загрузка',
                            color: Color(0xfffc8532),
                            backgroundColor: Color(0xffcaace0),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

import 'package:flutter_application_1/api/api_config.dart';
import 'api/auth_state.dart';
import 'knowledge/workspace.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/screens/admin/admin_shell.dart';

import 'package:flutter_application_1/theme/app_theme.dart';
import 'package:flutter_application_1/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeController.instance.restore();
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Контакт Бар — панель',
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeController.instance.mode,
          home: const AdminLoginScreen(),
        );
      },
    );
  }
}

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _loading = false;

  Future<void> _login() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': _email.text.trim(),
              'password': _password.text,
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (!mounted) return;
      if (res.statusCode != 200) {
        setState(() => _error = 'Неверные данные');
        return;
      }
      final body =
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final user = body['user'] as Map<String, dynamic>?;
      final role = user?['employee_role']?.toString() ?? '';
      if (role != 'Менеджер' &&
          role != 'Управляющий' &&
          role != 'Суперпользователь') {
        setState(() => _error = 'Нет доступа к панели');
        return;
      }
      AuthState.setFromJson(user!);
      AuthState.registrationToken = body['registration_token'] as String? ?? '';
      final navigator = Navigator.of(context);
      navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) => AdminShell(
            onExit: () => navigator.pushReplacement(
              MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _error = 'Нет связи с API');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AdminAccess(
    email: _email,
    password: _password,
    submit: _login,
    error: _error,
    loading: _loading,
  );
}

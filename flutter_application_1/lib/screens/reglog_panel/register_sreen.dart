import 'package:flutter/material.dart';
import 'package:flutter_application_1/screens/reglog_panel/login_screen.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/theme/app_colors.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();

  String? _selectedRole;
  String? _selectedBar;
  final List<String> _roles = [
    'Официант',
    'Бармен',
    'Менеджер',
    'Управляющий',
  ];
  List<String> _bars = const [
    'Дачный пр., 17к2',
    'Клочков пер., 6',
    'Коломяжский пр., 15к2',
    'пл. Стачек, 7',
    'ул. Марата, 7',
    'Владимирский пр., 17',
    'ул. Садовая, 35',
    'ул. Садовая, 41',
    'пр. Просвещения, 25',
    'Средний пр. В.О., 28',
    'пр. Чернышевского, 11',
    'ул. Бухарестская, 74',
    '2-я Красноармейская, 9/3',
    'Невский пр., 8',
    'пр. Науки, 23к2',
    'Гаккелевская ул., 34',
  ];

  static const _baseUrl = 'http://127.0.0.1:8000';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBars();
  }

  Future<void> _loadBars() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/bars'));
      if (response.statusCode != 200) return;
      final decoded = jsonDecode(response.body);
      if (decoded is! List || decoded.isEmpty) return;
      setState(() {
        _bars = List<String>.from(decoded);
      });
    } catch (_) {}
  }

  void _goToLoginScreen() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  Future<String?> registerUser() async {
    final url = Uri.parse("$_baseUrl/register");

    if (_selectedRole == null) return "Выбери роль";
    if (_selectedBar == null) return "Выбери бар";

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "username": _usernameController.text.trim(),
          "email": _emailController.text.trim(),
          "password": _passwordController.text,
          "employee_role": _selectedRole,
          "bar": _selectedBar,
        }),
      );

      if (response.statusCode == 200) return null;
      return "Ошибка ${response.statusCode}: ${response.body}";
    } catch (e) {
      return "Нет связи с API: $e";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.person_add_rounded,
                    size: 36,
                    color: AppColors.accent,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Регистрация',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Создай аккаунт для доступа\nк академии',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'Как вас зовут',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Пароль',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Роль',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                items: _roles.map((role) {
                  return DropdownMenuItem(value: role, child: Text(role));
                }).toList(),
                onChanged: (value) => setState(() => _selectedRole = value),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedBar,
                isExpanded: true,
                menuMaxHeight: 320,
                decoration: const InputDecoration(
                  labelText: 'Из какого вы бара',
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
                items: _bars.map((bar) {
                  return DropdownMenuItem(
                    value: bar,
                    child: Text(bar, overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _selectedBar = value),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : () async {
                          setState(() => _isLoading = true);
                          final error = await registerUser();
                          if (!context.mounted) return;
                          setState(() => _isLoading = false);
                          if (error != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error)),
                            );
                            return;
                          }
                          _goToLoginScreen();
                        },
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                        )
                      : const Text('Зарегистрироваться'),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: _goToLoginScreen,
                  child: const Text('Уже есть аккаунт? Войти'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

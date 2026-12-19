import 'package:flutter_application_1/widgets/club.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/api/auth_state.dart';
import 'dart:convert';
import '../../api/api_config.dart';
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
  final List<String> _roles = ['Официант', 'Бармен', 'Менеджер', 'Управляющий'];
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

  static const _baseUrl = ApiConfig.baseUrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBars();
  }

  Future<void> _loadBars() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/bars'))
          .timeout(const Duration(seconds: 6));
      if (!mounted || response.statusCode != 200) return;
      final decoded = jsonDecode(response.body);
      if (decoded is! List || decoded.isEmpty) return;
      setState(() {
        _bars = List<String>.from(decoded);
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<String?> registerUser() async {
    final url = Uri.parse("$_baseUrl/register");

    if (_selectedRole == null) return "Выбери роль";
    if (_selectedBar == null) return "Выбери бар";

    try {
      final response = await http
          .post(
            url,
            headers: {
              "Content-Type": "application/json",
              "Authorization": "Bearer ${AuthState.registrationToken}",
            },
            body: jsonEncode({
              "username": _usernameController.text.trim(),
              "email": _emailController.text.trim(),
              "password": _passwordController.text,
              "employee_role": _selectedRole,
              "bar": _selectedBar,
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) return null;
      if (response.statusCode == 401) return 'Войдите в панель заново';
      if (response.statusCode == 403) {
        return 'Недостаточно прав для создания сотрудника';
      }
      return response.statusCode == 422
          ? "Проверьте данные и адрес почты"
          : "Регистрация не удалась. Проверьте данные или попробуйте позже.";
    } catch (e) {
      return "Нет связи с сервером. Попробуйте позже.";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 490),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ClubBanner(
                    'Новый сотрудник',
                    'Учётная запись академии',
                  ),
                  const SizedBox(height: 24),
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
                                ScaffoldMessenger.of(
                                  context,
                                ).showSnackBar(SnackBar(content: Text(error)));
                                return;
                              }
                              Navigator.pop(context, true);
                            },
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Создать аккаунт'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Отмена'),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

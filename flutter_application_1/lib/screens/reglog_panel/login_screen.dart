import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/navigation_table.dart';
import 'package:flutter_application_1/screens/reglog_panel/register_sreen.dart';
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/api/auth_state.dart';

class LoginScreen extends StatefulWidget {
  static const artwork = ResizeImage(
    AssetImage("assets/login.png"),
    width: 1062,
  );
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Заполните поля');
      return;
    }
    if (!email.contains('@')) {
      _showMessage('Некорректный email');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 12));
      if (!mounted) return;
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final user = body['user'];
        if (user is Map<String, dynamic>) AuthState.setFromJson(user);
        _goToMainScreen();
      } else {
        _showMessage('Неверный email или пароль');
      }
    } catch (e) {
      if (mounted) _showMessage('Нет связи с сервером');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  void _goToMainScreen() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  void _goToRegisterScreen() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  static const ink = Color(0xff302b40);

  Widget field(bool password) {
    return Positioned(
      left: 88,
      top: password ? 484 : 441,
      width: 216,
      height: 37,
      child: TextField(
        controller: password ? _passwordController : _emailController,
        keyboardType: password
            ? TextInputType.visiblePassword
            : TextInputType.emailAddress,
        autofillHints: [
          password ? AutofillHints.password : AutofillHints.username,
        ],
        textInputAction: password ? TextInputAction.done : TextInputAction.next,
        onSubmitted: password
            ? (_) {
                if (!_isLoading) _login();
              }
            : null,
        obscureText: password && _obscurePassword,
        cursorColor: ink,
        style: const TextStyle(color: ink, fontSize: 14),
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: const Color(0xfffaeceb),
          enabledBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(22)),
            borderSide: BorderSide(color: ink, width: 2),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(22)),
            borderSide: BorderSide(color: Color(0xffdf6012), width: 2),
          ),
          contentPadding: const EdgeInsets.only(right: 10),
          hintText: password ? 'Пароль' : 'Электронная почта',
          hintStyle: const TextStyle(color: Color(0xff686078), fontSize: 13),
          prefixIconConstraints: const BoxConstraints.tightFor(
            width: 37,
            height: 37,
          ),
          prefixIcon: Icon(
            password ? Icons.lock_outline : Icons.mail_outline,
            size: 16,
            color: ink,
          ),
          suffixIconConstraints: const BoxConstraints.tightFor(
            width: 41,
            height: 37,
          ),
          suffixIcon: password
              ? IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: _obscurePassword
                      ? 'Показать пароль'
                      : 'Скрыть пароль',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 16,
                    color: ink,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ink,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth.clamp(340.0, 440.0);
            final artHeight = 684 * width / 402;
            final header = (box.maxHeight - artHeight).clamp(
              72.0,
              double.infinity,
            );
            return SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(
                    height: header,
                    child: const Align(
                      alignment: Alignment(0, 0.55),
                      child: Text(
                        'КОНТАКТ БАР',
                        style: TextStyle(
                          color: Color(0xfffff4e8),
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: SizedBox(
                      width: width,
                      child: FittedBox(
                        child: SizedBox(
                          width: 402,
                          height: 684,
                          child: AutofillGroup(
                            child: Stack(
                              children: [
                                Positioned(
                                  left: 24,
                                  top: 0,
                                  width: 354,
                                  height: 684,
                                  child: const Image(
                                    image: LoginScreen.artwork,
                                    fit: BoxFit.fill,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                                // Coordinates in the original 402 x 874 design, offset by the header.
                                Transform.translate(
                                  offset: const Offset(0, -190),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      field(false),
                                      field(true),
                                      Positioned(
                                        left: 89,
                                        top: 526,
                                        width: 216,
                                        height: 37,
                                        child: FilledButton(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: const Color(
                                              0xfffc8532,
                                            ),
                                            foregroundColor: ink,
                                            disabledBackgroundColor:
                                                const Color(0xfffc8532),
                                            side: const BorderSide(
                                              color: ink,
                                              width: 2,
                                            ),
                                          ),
                                          onPressed: _isLoading ? null : _login,
                                          child: _isLoading
                                              ? const SizedBox.square(
                                                  dimension: 17,
                                                  child:
                                                      CircularProgressIndicator(
                                                        color: ink,
                                                        strokeWidth: 2,
                                                      ),
                                                )
                                              : const Text(
                                                  'Войти',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      Positioned(
                                        left: 89,
                                        top: 563,
                                        width: 216,
                                        height: 38,
                                        child: TextButton(
                                          style: TextButton.styleFrom(
                                            foregroundColor: ink,
                                          ),
                                          onPressed: _isLoading
                                              ? null
                                              : _goToRegisterScreen,
                                          child: const Text(
                                            'Создать аккаунт',
                                            style: TextStyle(fontSize: 13),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

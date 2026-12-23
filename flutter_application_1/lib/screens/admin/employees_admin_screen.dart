import '../reglog_panel/register_sreen.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/theme/app_colors.dart';

class EmployeesAdminScreen extends StatefulWidget {
  const EmployeesAdminScreen({super.key});

  @override
  State<EmployeesAdminScreen> createState() => _EmployeesAdminScreenState();
}

class _EmployeesAdminScreenState extends State<EmployeesAdminScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _people = [];
  String _query = '';
  String _role = 'Все';

  static const _roles = [
    'Все',
    'Официант',
    'Бармен',
    'Менеджер',
    'Управляющий',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/employees'));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      setState(() {
        _people = ((body['employees'] ?? []) as List)
            .cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Не удалось загрузить сотрудников';
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _visible {
    final q = _query.trim().toLowerCase();
    return _people.where((p) {
      final role = (p['employee_role'] ?? '').toString();
      if (_role != 'Все' && role != _role) return false;
      if (q.isEmpty) return true;
      final name = (p['username'] ?? '').toString().toLowerCase();
      final email = (p['email'] ?? '').toString().toLowerCase();
      final bar = (p['bar'] ?? '').toString().toLowerCase();
      return name.contains(q) || email.contains(q) || bar.contains(q);
    }).toList();
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'Бармен':
        return const Color(0xFF5C8A6E);
      case 'Менеджер':
        return const Color(0xFFC4A35A);
      case 'Управляющий':
        return context.club.accent;
      default:
        return const Color(0xFF7A8AA0);
    }
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    String first(String s) => s.isEmpty ? '?' : s.substring(0, 1).toUpperCase();
    if (parts.length == 1) return first(parts.first);
    return first(parts.first) + first(parts.last);
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Scaffold(
      backgroundColor: context.club.background,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Сотрудники',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            fontFamily: "Roboto",
                            color: context.club.text,
                          ),
                        ),
                      ),
                      Text(
                        '${visible.length}',
                        style: TextStyle(color: context.club.textMuted),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Поиск по имени, почте или бару',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: context.club.textHint,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: _roles.map((r) {
                      final selected = r == _role;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _role = r),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? context.club.accent
                                  : context.club.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected
                                    ? context.club.accent
                                    : context.club.line,
                              ),
                            ),
                            child: Text(
                              r,
                              style: TextStyle(
                                color: selected
                                    ? context.club.background
                                    : context.club.text,
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cross = constraints.maxWidth > 1100
                          ? 3
                          : constraints.maxWidth > 720
                          ? 2
                          : 1;
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cross,
                          mainAxisExtent: 132,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: visible.length + 1,
                        itemBuilder: (context, i) => i < visible.length
                            ? _card(visible[i])
                            : OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.person_add_alt_1_rounded,
                                ),
                                label: const Text('Добавить сотрудника'),
                                onPressed: () async {
                                  final created = await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const RegisterScreen(),
                                    ),
                                  );
                                  if (created == true && mounted) {
                                    _query = '';
                                    _role = 'Все';
                                    await _load();
                                  }
                                },
                              ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _card(Map<String, dynamic> p) {
    final name = (p['username'] ?? '').toString();
    final role = (p['employee_role'] ?? '').toString();
    final bar = (p['bar'] ?? '').toString();
    final email = (p['email'] ?? '').toString();
    final color = _roleColor(role);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.club.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.subtle,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            foregroundImage: p['avatar'] == null
                ? null
                : NetworkImage("${ApiConfig.baseUrl}${p['avatar']}"),
            backgroundColor: color.withValues(alpha: 0.15),
            child: Text(
              _initials(name),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: context.club.text,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    role.isEmpty ? 'Без роли' : role,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  [
                    if (bar.isNotEmpty) bar,
                    if (email.isNotEmpty) email,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.club.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

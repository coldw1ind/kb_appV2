import 'package:flutter_application_1/widgets/club.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/api/auth_state.dart';
import 'package:flutter_application_1/screens/team_panel/person_screen.dart';
import 'package:flutter_application_1/theme/app_colors.dart';

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _people = [];
  String _query = '';
  String _filter = 'Все';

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
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/employees'),
      );
      if (response.statusCode != 200) throw Exception();
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final rows = (body['employees'] ?? []) as List<dynamic>;
      final myBar = AuthState.bar;
      final people = rows
          .cast<Map<String, dynamic>>()
          .where((p) => myBar.isEmpty || (p['bar'] ?? '').toString() == myBar)
          .toList();
      setState(() {
        _people = people;
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Не удалось загрузить команду';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filters = ['Все', 'Официант', 'Бармен', 'Менеджер'];
    final list = _people.where((p) {
      final name = (p['username'] ?? '').toString();
      final role = (p['employee_role'] ?? '').toString();
      return name.toLowerCase().contains(_query.toLowerCase()) &&
          (_filter == 'Все' || role == _filter);
    }).toList();

    return Scaffold(
      backgroundColor: context.club.background,
      body: SafeArea(
        child: _loading
            ? Center(
                child: CircularProgressIndicator(color: context.club.accent),
              )
            : _error != null
            ? Center(child: Text(_error!))
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionTitle('Команда', Icons.groups_rounded),
                        const SizedBox(height: 4),
                        Text(
                          AuthState.bar.isEmpty ? 'Все точки' : AuthState.bar,
                          style: TextStyle(
                            color: context.club.textMuted,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Поиск по имени или роли...',
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: context.club.textHint,
                            ),
                            suffixIcon: Icon(
                              Icons.tune_rounded,
                              color: context.club.textHint,
                            ),
                          ),
                          onChanged: (v) => setState(() => _query = v),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: filters.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, i) {
                              final f = filters[i];
                              final sel = _filter == f;
                              return GestureDetector(
                                onTap: () => setState(() => _filter = f),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: sel
                                        ? context.club.accent
                                        : context.club.surface,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: sel
                                          ? context.club.accent
                                          : context.club.line,
                                    ),
                                  ),
                                  child: Text(
                                    f,
                                    style: TextStyle(
                                      color: sel
                                          ? context.club.background
                                          : context.club.text,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: list.isEmpty
                        ? Center(
                            child: Text(
                              'Никого не нашли',
                              style: TextStyle(color: context.club.textMuted),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                            itemCount: list.length + 1,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              if (index == list.length) {
                                return Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: context.club.surface,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.card,
                                    ),
                                    border: Border.all(color: context.club.line),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: context.club.accent.withValues(
                                            alpha: 0.1,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.person_add_alt_1_rounded,
                                          color: context.club.accent,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Пригласить в команду',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              'Добавьте новых участников',
                                              style: TextStyle(
                                                color: context.club.textMuted,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right,
                                        color: context.club.textHint,
                                      ),
                                    ],
                                  ),
                                );
                              }
                              final p = list[index];
                              final name = (p['username'] ?? '').toString();
                              final role = (p['employee_role'] ?? '')
                                  .toString();
                              final initial = name.isEmpty
                                  ? '?'
                                  : name[0].toUpperCase();

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: context.club.surface,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.lg,
                                  ),
                                  boxShadow: AppShadows.subtle,
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.lg,
                                  ),
                                  onTap: () {
                                    final rawId = p['id'];
                                    final userId = rawId is int
                                        ? rawId
                                        : int.tryParse('$rawId');
                                    if (userId == null) return;
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PersonScreen(
                                          userId: userId,
                                          name: name,
                                          role: role,
                                          bar: (p['bar'] ?? AuthState.bar)
                                              .toString(),
                                        ),
                                      ),
                                    );
                                  },
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 24,
                                        backgroundColor: context.club.accent
                                            .withValues(alpha: 0.12),
                                        child: Text(
                                          initial,
                                          style: TextStyle(
                                            color: context.club.accent,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 16,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              role,
                                              style: TextStyle(
                                                color: context.club.accent,
                                                fontSize: 13,
                                              ),
                                            ),
                                            Container(
                                              margin: const EdgeInsets.only(
                                                top: 4,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: context.club.progressBg,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                role,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: context.club.textMuted,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.star_border_rounded,
                                        color: context.club.accent.withValues(
                                          alpha: 0.6,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

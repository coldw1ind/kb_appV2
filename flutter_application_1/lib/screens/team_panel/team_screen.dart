import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/api/auth_state.dart';
import 'package:flutter_application_1/screens/team_panel/person_screen.dart';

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
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/employees'));
      if (response.statusCode != 200) throw Exception();
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final rows = (body['employees'] ?? []) as List<dynamic>;
      final myBar = AuthState.bar;
      final people = rows.cast<Map<String, dynamic>>().where((p) => myBar.isEmpty || (p['bar'] ?? '').toString() == myBar).toList();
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
      return name.toLowerCase().contains(_query.toLowerCase()) && (_filter == 'Все' || role == _filter);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F5),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFE07A5F)))
            : _error != null
                ? Center(child: Text(_error!))
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Команда',
                              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -0.8, color: Color(0xFF2C221E)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AuthState.bar.isEmpty ? 'Все точки' : AuthState.bar,
                              style: const TextStyle(color: Color(0xFF8A7A72), fontSize: 15),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              decoration: InputDecoration(
                                hintText: 'Поиск по имени',
                                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFFB8A89E)),
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFEDE6E0))),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFEDE6E0))),
                              ),
                              onChanged: (v) => setState(() => _query = v),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 38,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: filters.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 8),
                                itemBuilder: (_, i) {
                                  final f = filters[i];
                                  final sel = _filter == f;
                                  return GestureDetector(
                                    onTap: () => setState(() => _filter = f),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: sel ? const Color(0xFFE07A5F) : Colors.white,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: sel ? const Color(0xFFE07A5F) : const Color(0xFFEDE6E0)),
                                      ),
                                      child: Text(
                                        f,
                                        style: TextStyle(
                                          color: sel ? Colors.white : const Color(0xFF2C221E),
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
                            ? const Center(child: Text('Никого не нашли', style: TextStyle(color: Color(0xFF8A7A72))))
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                                itemCount: list.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 10),
                                itemBuilder: (_, index) {
                                  final p = list[index];
                                  final name = (p['username'] ?? '').toString();
                                  final role = (p['employee_role'] ?? '').toString();
                                  final isMe = p['id'] == AuthState.id;
                                  final initial = name.isEmpty ? '?' : name[0].toUpperCase();

                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 3))],
                                    ),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(18),
                                      onTap: () {
                                        final rawId = p['id'];
                                        final userId = rawId is int ? rawId : int.tryParse('$rawId');
                                        if (userId == null) return;
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => PersonScreen(
                                              userId: userId,
                                              name: name,
                                              role: role,
                                              bar: (p['bar'] ?? AuthState.bar).toString(),
                                            ),
                                          ),
                                        );
                                      },
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 24,
                                            backgroundColor: const Color(0xFFF8EDE8),
                                            child: Text(initial, style: const TextStyle(color: Color(0xFFE07A5F), fontWeight: FontWeight.w700, fontSize: 16)),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(isMe ? '$name (вы)' : name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                                                const SizedBox(height: 2),
                                                Text(role, style: const TextStyle(color: Color(0xFF8A7A72), fontSize: 13)),
                                              ],
                                            ),
                                          ),
                                          const Icon(Icons.chevron_right_rounded, color: Color(0xFFC4B8B0)),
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

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/auth_state.dart';

class LearningScreen extends StatefulWidget {
  const LearningScreen({super.key});

  @override
  State<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends State<LearningScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _sections = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final role = AuthState.role;
    if (role.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    try {
      final res = await http.get(Uri.parse('http://127.0.0.1:8000/sections?role=$role'));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      setState(() {
        _sections = ((body['sections'] ?? []) as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  IconData _iconFor(String title) {
    final t = title.toLowerCase();
    if (t.contains('коктейл') || t.contains('бар')) return Icons.local_bar_outlined;
    if (t.contains('сервис')) return Icons.room_service_outlined;
    if (t.contains('меню')) return Icons.restaurant_menu_outlined;
    return Icons.menu_book_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F5),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFE07A5F)))
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                children: [
                  const Text(
                    'Обучение',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      color: Color(0xFF2C221E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Развивай навыки. Повышай стандарты.\nВдохновляй гостей.',
                    style: TextStyle(color: Color(0xFF8A7A72), fontSize: 15, height: 1.4),
                  ),
                  const SizedBox(height: 28),
                  if (_sections.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: Center(child: Text('Пока нет разделов', style: TextStyle(color: Color(0xFF8A7A72)))),
                    )
                  else
                    ..._sections.map((s) {
                      final title = s['title'].toString();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => _SectionScreen(sectionId: s['id'] as int, title: title),
                                ),
                              );
                            },
                            child: Row(
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8EDE8),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(_iconFor(title), color: const Color(0xFFE07A5F), size: 26),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    title,
                                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded, color: Color(0xFFC4B8B0)),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
      ),
    );
  }
}

class _SectionScreen extends StatefulWidget {
  final int sectionId;
  final String title;
  const _SectionScreen({required this.sectionId, required this.title});

  @override
  State<_SectionScreen> createState() => _SectionScreenState();
}

class _SectionScreenState extends State<_SectionScreen> {
  List<Map<String, dynamic>> _tests = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await http.get(Uri.parse('http://127.0.0.1:8000/tests?section_id=${widget.sectionId}'));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    setState(() => _tests = ((body['tests'] ?? []) as List).cast<Map<String, dynamic>>());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F5),
      appBar: AppBar(title: Text(widget.title), backgroundColor: Colors.transparent, elevation: 0),
      body: _tests.isEmpty
          ? const Center(child: Text('В разделе пока нет тестов', style: TextStyle(color: Color(0xFF8A7A72))))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: _tests.map((t) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 12, offset: const Offset(0, 3))],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.quiz_outlined, color: Color(0xFFE07A5F)),
                        const SizedBox(width: 12),
                        Expanded(child: Text(t['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w600))),
                        const Icon(Icons.chevron_right_rounded, color: Color(0xFFC4B8B0)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

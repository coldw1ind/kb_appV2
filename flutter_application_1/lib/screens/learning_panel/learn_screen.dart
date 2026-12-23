import '../../knowledge/workspace.dart';
import 'package:flutter_application_1/widgets/club.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/auth_state.dart';
import 'package:flutter_application_1/theme/app_colors.dart';
import 'package:flutter_application_1/api/api_config.dart';
import 'test_play_screen.dart';
import 'menu_screen.dart';

class LearningScreen extends StatefulWidget {
  const LearningScreen({super.key});

  @override
  State<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends State<LearningScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _sections = [];
  Map<int, Map<String, dynamic>> _attempts = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _roleFilter = 'Все';
  static const _roles = [
    'Все',
    'Официант',
    'Бармен',
    'Менеджер',
    'Управляющий',
  ];

  Future<void> _load() async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/sections'));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final map = <int, Map<String, dynamic>>{};
      if (AuthState.id != null) {
        final ares = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/me/attempts?user_id=${AuthState.id}'),
        );
        if (ares.statusCode == 200) {
          final rows = (jsonDecode(ares.body)['attempts'] ?? []) as List;
          for (final row in rows) {
            final item = row as Map<String, dynamic>;
            map[item['test_id'] as int] = item;
          }
        }
      }
      setState(() {
        _sections = ((body['sections'] ?? []) as List)
            .cast<Map<String, dynamic>>();
        _attempts = map;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  String query = '';
  List<Map<String, dynamic>> get _visible => _sections
      .where(
        (s) =>
            (_roleFilter == 'Все' || s['role'] == _roleFilter) &&
            s['title'].toString().toLowerCase().contains(query),
      )
      .toList();

  Widget _menuCard() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: context.club.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          boxShadow: AppShadows.subtle,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MenuScreen()),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: context.club.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.restaurant_menu,
                  color: context.club.accent,
                  size: 26,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Меню',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: context.club.text,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Блюда и напитки',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.club.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: context.club.textHint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(String title) {
    final t = title.toLowerCase();
    if (t.contains('коктейл') || t.contains('бар')) {
      return Icons.local_bar_outlined;
    }
    if (t.contains('сервис')) return Icons.room_service_outlined;
    if (t.contains('меню')) return Icons.restaurant_menu_outlined;
    return Icons.menu_book_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.club.background,
      body: SafeArea(
        child: _loading
            ? Center(
                child: CircularProgressIndicator(color: context.club.accent),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                children: [
                  const SectionTitle('Обучение', Icons.school_rounded),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const KnowledgeSpace()),
                    ),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: const Text('База знаний'),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Курсы и практика для твоей смены',
                    style: TextStyle(
                      color: context.club.textMuted,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: TextFormField(
                      initialValue: query,
                      onChanged: (v) =>
                          setState(() => query = v.trim().toLowerCase()),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Поиск по курсам',
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: _roles
                          .map(
                            (r) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(r),
                                selected: r == _roleFilter,
                                onSelected: (_) =>
                                    setState(() => _roleFilter = r),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (query.isEmpty) _menuCard(),
                  if (_visible.isEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: Center(
                        child: Text(
                          'Пока нет разделов',
                          style: TextStyle(color: context.club.textMuted),
                        ),
                      ),
                    ),
                  // ← ИЗМЕНЕНО: убрал лишний SizedBox(height: 12), т.к. отступ теперь внутри _menuCard
                  ..._visible.map((s) {
                    final title = s['title'].toString();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              (context.club.dark
                                  ? const [
                                      Color(0xff594474),
                                      Color(0xff584052),
                                      Color(0xff324f58),
                                    ]
                                  : const [
                                      Color(0xffebdefb),
                                      Color(0xffffe5e9),
                                      Color(0xffd5eff1),
                                    ])[(s['id'] as int) % 3],
                              context.club.surface,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          boxShadow: AppShadows.subtle,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => _SectionScreen(
                                  sectionId: s['id'] as int,
                                  title: title,
                                  attempts: _attempts,
                                ),
                              ),
                            ).then((_) => _load());
                          },
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: context.club.accent.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  _iconFor(title),
                                  color: context.club.accent,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                        color: context.club.text,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Рецепты, техники, баланс вкусов',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: context.club.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: context.club.textHint,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 32),
                  Center(
                    child: Text(
                      'Знания делают напитки лучше.\nТы делаешь опыт незабываемым.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.club.textMuted,
                        fontSize: 14,
                        height: 1.4,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SectionScreen extends StatefulWidget {
  final int sectionId;
  final String title;
  final Map<int, Map<String, dynamic>> attempts;
  const _SectionScreen({
    required this.sectionId,
    required this.title,
    required this.attempts,
  });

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
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/tests?section_id=${widget.sectionId}'),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    setState(
      () =>
          _tests = ((body['tests'] ?? []) as List).cast<Map<String, dynamic>>(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.club.background,
      appBar: AppBar(
        title: Text(widget.title, style: const TextStyle(fontFamily: "Roboto")),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _tests.isEmpty
          ? Center(
              child: Text(
                'В разделе пока нет тестов',
                style: TextStyle(color: context.club.textMuted),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: _tests.map((t) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: context.club.line),
                      gradient: LinearGradient(
                        colors: [context.club.surfaceElevated, context.club.surface],
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: AppShadows.subtle,
                    ),
                    child: InkWell(
                      onTap: () async {
                        final done = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TestPlayScreen(
                              testId: t['id'] as int,
                              title: t['title'].toString(),
                            ),
                          ),
                        );
                        if (done == true && context.mounted) {
                          Navigator.pop(context, true);
                        }
                      },
                      child: Row(
                        children: [
                          Icon(
                            Icons.quiz_outlined,
                            color: context.club.accent,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              t['title'].toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (widget.attempts[t['id']]?['passed'] == true)
                            Padding(
                              padding: EdgeInsets.only(right: 6),
                              child: Icon(
                                Icons.check_circle,
                                color: context.club.success,
                                size: 18,
                              ),
                            ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: context.club.textHint,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

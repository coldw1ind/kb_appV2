import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/theme/app_colors.dart';

class TestsAdminScreen extends StatefulWidget {
  const TestsAdminScreen({super.key});

  @override
  State<TestsAdminScreen> createState() => _TestsAdminScreenState();
}

class _TestsAdminScreenState extends State<TestsAdminScreen> {
  static const _roles = ['Официант', 'Бармен', 'Менеджер', 'Управляющий'];

  bool _loading = true;
  String? _error;
  String _roleFilter = 'Все';
  List<_Section> _sections = [];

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
      final all = <_Section>[];
      for (final role in _roles) {
        final res = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/sections?role=$role'),
        );
        if (res.statusCode != 200) continue;
        final sections = ((jsonDecode(res.body)['sections'] ?? []) as List)
            .cast<Map<String, dynamic>>();
        for (final s in sections) {
          final id = s['id'] as int;
          final testsRes = await http.get(
            Uri.parse('${ApiConfig.baseUrl}/tests?section_id=$id'),
          );
          final tests = testsRes.statusCode == 200
              ? ((jsonDecode(testsRes.body)['tests'] ?? []) as List)
                    .cast<Map<String, dynamic>>()
              : <Map<String, dynamic>>[];
          all.add(
            _Section(
              id: id,
              title: s['title'].toString(),
              role: s['role'].toString(),
              tests: tests
                  .map(
                    (t) => _TestItem(
                      id: t['id'] as int,
                      title: t['title'].toString(),
                    ),
                  )
                  .toList(),
            ),
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _sections = all;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Не удалось загрузить курсы';
          _loading = false;
        });
      }
    }
  }

  String query = '';
  List<_Section> get _visible => _sections
      .where(
        (s) =>
            (_roleFilter == 'Все' || s.role == _roleFilter) &&
            (s.title.toLowerCase().contains(query) ||
                s.tests.any((t) => t.title.toLowerCase().contains(query))),
      )
      .toList();
  Future<void> _createSection() async {
    final title = TextEditingController();
    var role = 'Официант';

    final ok = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          const fieldTextStyle = TextStyle(
            color: Color(0xFFD6D3E3),
            fontSize: 15,
            fontWeight: FontWeight.w500,
          );
          const labelStyle = TextStyle(
            color: Color(0xFF9C98B3),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          );
          InputDecoration deco(String label) => InputDecoration(
            labelText: label,
            labelStyle: labelStyle,
            floatingLabelStyle: labelStyle,
            isDense: true,
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
            ),
          );

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 28,
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.line),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: AppColors.accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Новый раздел',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(width: 4),
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              shape: const CircleBorder(),
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.background,
                              elevation: 0,
                            ),
                            child: const Icon(Icons.check_rounded, size: 22),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: title,
                      style: fieldTextStyle,
                      decoration: deco('Название'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      dropdownColor: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      menuMaxHeight: 240,
                      icon: const Icon(
                        Icons.expand_more_rounded,
                        color: AppColors.textMuted,
                      ),
                      style: fieldTextStyle,
                      decoration: deco('Роль'),
                      items: _roles
                          .map(
                            (r) => DropdownMenuItem(value: r, child: Text(r)),
                          )
                          .toList(),
                      onChanged: (v) => setLocal(() => role = v ?? role),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    await http.post(
      Uri.parse('${ApiConfig.baseUrl}/sections'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'title': title.text.trim(), 'role': role}),
    );
    await _load();
  }

  Future<void> _renameSection(_Section section) async {
    final title = TextEditingController(text: section.title);
    var role = section.role;

    final ok = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          const fieldTextStyle = TextStyle(
            color: Color(0xFFD6D3E3),
            fontSize: 15,
            fontWeight: FontWeight.w500,
          );
          const labelStyle = TextStyle(
            color: Color(0xFF9C98B3),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          );
          InputDecoration deco(String label) => InputDecoration(
            labelText: label,
            labelStyle: labelStyle,
            floatingLabelStyle: labelStyle,
            isDense: true,
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
            ),
          );

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 28,
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.line),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            color: AppColors.accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Раздел',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(width: 4),
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              shape: const CircleBorder(),
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.background,
                              elevation: 0,
                            ),
                            child: const Icon(Icons.check_rounded, size: 22),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: title,
                      style: fieldTextStyle,
                      decoration: deco('Название'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      dropdownColor: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      menuMaxHeight: 240,
                      icon: const Icon(
                        Icons.expand_more_rounded,
                        color: AppColors.textMuted,
                      ),
                      style: fieldTextStyle,
                      decoration: deco('Роль'),
                      items: _roles
                          .map(
                            (r) => DropdownMenuItem(value: r, child: Text(r)),
                          )
                          .toList(),
                      onChanged: (v) => setLocal(() => role = v ?? role),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    await http.put(
      Uri.parse('${ApiConfig.baseUrl}/sections/${section.id}'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'title': title.text.trim(), 'role': role}),
    );
    await _load();
  }

  Future<void> _deleteSection(_Section section) async {
    final ok = await _confirm(
      'Удалить раздел «${section.title}» и все его тесты?',
    );
    if (!ok) return;
    await http.delete(Uri.parse('${ApiConfig.baseUrl}/sections/${section.id}'));
    await _load();
  }

  Future<void> _editTest({_Section? section, _TestItem? existing}) async {
    final result = await showDialog<_TestDraft>(
      context: context,
      builder: (ctx) => _TestEditorDialog(
        initialTitle: existing?.title ?? '',
        initialQuestions: const [],
        loadExisting: existing == null
            ? null
            : () async {
                final res = await http.get(
                  Uri.parse('${ApiConfig.baseUrl}/tests/${existing.id}'),
                );
                if (res.statusCode != 200) return <_QuestionDraft>[];
                final body = jsonDecode(res.body) as Map<String, dynamic>;
                final qs = (body['questions'] ?? []) as List;
                return qs.map((q) {
                  final item = q as Map<String, dynamic>;
                  final opts = ((item['options'] ?? []) as List)
                      .map((e) => e.toString())
                      .toList();
                  return _QuestionDraft(
                    text: item['question'].toString(),
                    options: opts.isEmpty ? ['', ''] : opts,
                    correct: item['correct_index'] is int
                        ? item['correct_index'] as int
                        : 0,
                  );
                }).toList();
              },
      ),
    );
    if (result == null) return;

    if (existing == null) {
      if (section == null) return;
      await http.post(
        Uri.parse('${ApiConfig.baseUrl}/tests'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'section_id': section.id,
          'title': result.title,
          'role': section.role,
          'is_attestation': result.isAttestation,
          'questions': result.questions.map((q) => q.toJson()).toList(),
        }),
      );
    } else {
      await http.put(
        Uri.parse('${ApiConfig.baseUrl}/tests/${existing.id}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'title': result.title,
          'questions': result.questions.map((q) => q.toJson()).toList(),
        }),
      );
    }
    await _load();
  }

  Future<void> _showResults(_TestItem test) async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/tests/${test.id}/results'),
    );
    if (!mounted) return;
    final items = res.statusCode == 200
        ? ((jsonDecode(res.body)['results'] ?? []) as List)
              .cast<Map<String, dynamic>>()
        : <Map<String, dynamic>>[];
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Результаты · ${test.title}'),
        content: SizedBox(
          width: 420,
          child: items.isEmpty
              ? const Text('Пока никто не проходил')
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: items.map((r) {
                      final passed = r['passed'] == true;
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(r['username'].toString()),
                        subtitle: Text('${r['score']} / ${r['total']}'),
                        trailing: Text(
                          passed ? 'Зачёт' : 'Не зачёт',
                          style: TextStyle(
                            color: passed ? AppColors.success : AppColors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteTest(_TestItem test) async {
    final ok = await _confirm('Удалить тест «${test.title}»?');
    if (!ok) return;
    await http.delete(Uri.parse('${ApiConfig.baseUrl}/tests/${test.id}'));
    await _load();
  }

  Future<bool> _confirm(String text) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Подтвердить'),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  // ← НОВОЕ: подбор обложки (иконка + градиент) по названию/роли раздела
  _CourseCover _coverFor(_Section section) {
    final t = '${section.title} ${section.role}'.toLowerCase();

    if (t.contains('бар') || t.contains('коктейл') || t.contains('напит')) {
      return const _CourseCover(
        icon: Icons.local_bar_rounded,
        colors: [Color(0xFF5B3CC4), Color(0xFF2A1B5E)],
      );
    }
    if (t.contains('продаж') || t.contains('меню') || t.contains('блюд')) {
      return const _CourseCover(
        icon: Icons.trending_up_rounded,
        colors: [Color(0xFFD97757), Color(0xFF7A3B2E)],
      );
    }
    if (t.contains('сервис') || t.contains('гост') || t.contains('официант')) {
      return const _CourseCover(
        icon: Icons.room_service_rounded,
        colors: [Color(0xFF2E8B57), Color(0xFF164832)],
      );
    }
    if (t.contains('менедж') ||
        t.contains('управл') ||
        t.contains('персонал')) {
      return const _CourseCover(
        icon: Icons.groups_rounded,
        colors: [Color(0xFF3D6FB4), Color(0xFF1E335C)],
      );
    }
    if (t.contains('безопас') ||
        t.contains('санитар') ||
        t.contains(' hygiene')) {
      return const _CourseCover(
        icon: Icons.health_and_safety_rounded,
        colors: [Color(0xFFB43D5C), Color(0xFF5C1E2C)],
      );
    }
    return const _CourseCover(
      icon: Icons.menu_book_rounded,
      colors: [Color(0xFF6B4FD8), Color(0xFF2B1F5A)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createSection,
        icon: const Icon(Icons.add),
        label: const Text('Раздел'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Курсы',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${_visible.length} разделов',
                        style: TextStyle(
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextFormField(
                    initialValue: query,
                    onChanged: (v) =>
                        setState(() => query = v.trim().toLowerCase()),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Поиск по курсам и тестам',
                    ),
                  ),
                ),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: ['Все', ..._roles].map((r) {
                      final selected = r == _roleFilter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(r),
                          selected: selected,
                          onSelected: (_) => setState(() => _roleFilter = r),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _visible.isEmpty
                      ? const Center(
                          child: Text(
                            'Разделов пока нет',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final width = constraints.maxWidth;
                            final crossAxisCount = width < 460
                                ? 1
                                : width >= 1100
                                ? 4
                                : width >= 760
                                ? 3
                                : 2;

                            return GridView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    mainAxisExtent: 246,
                                  ),
                              itemCount: _visible.length,
                              itemBuilder: (context, i) {
                                final section = _visible[i];
                                return _SectionTile(
                                  section: section,
                                  cover: _coverFor(section),
                                  onTap: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => _SectionDetail(
                                          section: section,
                                          onAdd: () =>
                                              _editTest(section: section),
                                          onEdit: (t) => _editTest(
                                            section: section,
                                            existing: t,
                                          ),
                                          onDelete: _deleteTest,
                                          onResults: _showResults,
                                        ),
                                      ),
                                    );
                                    _load();
                                  },
                                  onEdit: () => _renameSection(section),
                                  onDelete: () => _deleteSection(section),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _CourseCover {
  final IconData icon;
  final List<Color> colors;
  const _CourseCover({required this.icon, required this.colors});
}

class _SectionTile extends StatelessWidget {
  final _Section section;
  final _CourseCover cover;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SectionTile({
    required this.section,
    required this.cover,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Обложка с градиентом и иконкой
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: cover.colors,
                      ),
                    ),
                  ),
                  // Декоративные круги
                  Positioned(
                    right: -30,
                    top: -30,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Positioned(
                    left: -20,
                    bottom: -40,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Center(
                    child: Icon(
                      cover.icon,
                      color: Colors.white.withValues(alpha: 0.9),
                      size: 44,
                    ),
                  ),
                  // Бейдж роли
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        section.role,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  // Кнопки действий
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Row(
                      children: [
                        _TileAction(
                          icon: Icons.edit_outlined,
                          tooltip: 'Редактировать',
                          onTap: onEdit,
                        ),
                        const SizedBox(width: 6),
                        _TileAction(
                          icon: Icons.delete_outline,
                          tooltip: 'Удалить',
                          color: AppColors.error,
                          onTap: onDelete,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Текстовая часть
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${section.tests.length} тестов',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TileAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;

  const _TileAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.45),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(icon, color: color, size: 17),
          ),
        ),
      ),
    );
  }
}

class _Section {
  final int id;
  final String title;
  final String role;
  final List<_TestItem> tests;
  _Section({
    required this.id,
    required this.title,
    required this.role,
    required this.tests,
  });
}

class _TestItem {
  final int id;
  final String title;
  _TestItem({required this.id, required this.title});
}

class _QuestionDraft {
  final TextEditingController text;
  final List<TextEditingController> options;
  int correct;
  _QuestionDraft({
    required String text,
    required List<String> options,
    required this.correct,
  }) : text = TextEditingController(text: text),
       options = options.map((e) => TextEditingController(text: e)).toList();

  Map<String, dynamic> toJson() => {
    'question': text.text.trim(),
    'options': options
        .map((e) => e.text.trim())
        .where((e) => e.isNotEmpty)
        .toList(),
    'correct_index': correct,
  };
}

class _TestDraft {
  final String title;
  final List<_QuestionDraft> questions;
  final bool isAttestation;
  _TestDraft({
    required this.title,
    required this.questions,
    this.isAttestation = false,
  });
}

class _TestEditorDialog extends StatefulWidget {
  final String initialTitle;
  final List<_QuestionDraft> initialQuestions;
  final Future<List<_QuestionDraft>> Function()? loadExisting;

  const _TestEditorDialog({
    required this.initialTitle,
    required this.initialQuestions,
    this.loadExisting,
  });

  @override
  State<_TestEditorDialog> createState() => _TestEditorDialogState();
}

class _TestEditorDialogState extends State<_TestEditorDialog> {
  late final TextEditingController _title;
  late List<_QuestionDraft> _questions;
  bool _loading = false;
  bool _attestation = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.initialTitle);
    _questions = widget.initialQuestions
        .map(
          (q) => _QuestionDraft(
            text: q.text.text,
            options: q.options.map((c) => c.text).toList(),
            correct: q.correct,
          ),
        )
        .toList();
    if (widget.loadExisting != null) {
      _loading = true;
      widget.loadExisting!().then((qs) {
        if (!mounted) return;
        setState(() {
          _questions = qs;
          _loading = false;
        });
      });
    }
  }

  void _addQuestion() {
    setState(() {
      _questions.add(_QuestionDraft(text: '', options: ['', ''], correct: 0));
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.initialTitle.isEmpty ? 'Новый тест' : 'Редактировать тест',
      ),
      content: SizedBox(
        width: 520,
        child: _loading
            ? const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _title,
                      decoration: const InputDecoration(
                        labelText: 'Название теста',
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._questions.asMap().entries.map(
                      (e) => _questionCard(e.key, e.value),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _addQuestion,
                        icon: const Icon(Icons.add),
                        label: const Text('Вопрос'),
                      ),
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        Row(
          children: [
            const Text('Аттестация'),
            Switch(
              value: _attestation,
              onChanged: (v) => setState(() => _attestation = v),
            ),
          ],
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: () {
            final title = _title.text.trim();
            if (title.isEmpty) return;
            final clean = _questions
                .where(
                  (q) =>
                      q.text.text.trim().isNotEmpty &&
                      q.options.where((o) => o.text.trim().isNotEmpty).length >=
                          2,
                )
                .toList();
            Navigator.pop(
              context,
              _TestDraft(
                title: title,
                questions: clean,
                isAttestation: _attestation,
              ),
            );
          },
          child: const Text('Сохранить'),
        ),
      ],
    );
  }

  Widget _questionCard(int index, _QuestionDraft q) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: q.text,
                  decoration: InputDecoration(labelText: 'Вопрос ${index + 1}'),
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _questions.removeAt(index)),
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          RadioGroup<int>(
            groupValue: q.correct,
            onChanged: (v) => setState(() => q.correct = v ?? 0),
            child: Column(
              children: q.options.asMap().entries.map((e) {
                return Row(
                  children: [
                    Radio<int>(value: e.key),
                    Expanded(
                      child: TextField(
                        controller: e.value,
                        decoration: InputDecoration(
                          labelText: 'Вариант ${e.key + 1}',
                        ),
                      ),
                    ),
                    if (q.options.length > 2)
                      IconButton(
                        onPressed: () => setState(() {
                          q.options.removeAt(e.key);
                          if (q.correct >= q.options.length) q.correct = 0;
                        }),
                        icon: const Icon(Icons.remove_circle_outline, size: 18),
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () =>
                  setState(() => q.options.add(TextEditingController())),
              child: const Text('Ещё вариант'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionDetail extends StatelessWidget {
  final _Section section;
  final VoidCallback onAdd;
  final void Function(_TestItem) onEdit;
  final void Function(_TestItem) onDelete;
  final void Function(_TestItem) onResults;

  const _SectionDetail({
    required this.section,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onResults,
  });

  // Обложка по названию теста
  _CourseCover _testCover(_TestItem t) {
    final s = t.title.toLowerCase();
    if (s.contains('коктейл') || s.contains('бар') || s.contains('напит')) {
      return const _CourseCover(
        icon: Icons.local_bar_rounded,
        colors: [Color(0xFF5B3CC4), Color(0xFF2A1B5E)],
      );
    }
    if (s.contains('продаж') || s.contains('меню') || s.contains('блюд')) {
      return const _CourseCover(
        icon: Icons.trending_up_rounded,
        colors: [Color(0xFFD97757), Color(0xFF7A3B2E)],
      );
    }
    if (s.contains('сервис') || s.contains('гост')) {
      return const _CourseCover(
        icon: Icons.room_service_rounded,
        colors: [Color(0xFF2E8B57), Color(0xFF164832)],
      );
    }
    if (s.contains('безопас') || s.contains('санитар')) {
      return const _CourseCover(
        icon: Icons.health_and_safety_rounded,
        colors: [Color(0xFFB43D5C), Color(0xFF5C1E2C)],
      );
    }
    return _CourseCover(
      icon: Icons.quiz_rounded,
      colors: _gradientForRole(section.role),
    );
  }

  List<Color> _gradientForRole(String role) {
    switch (role) {
      case 'Бармен':
        return const [Color(0xFF5B3CC4), Color(0xFF2A1B5E)];
      case 'Официант':
        return const [Color(0xFF2E8B57), Color(0xFF164832)];
      case 'Менеджер':
        return const [Color(0xFF3D6FB4), Color(0xFF1E335C)];
      case 'Управляющий':
        return const [Color(0xFF6B4FD8), Color(0xFF2B1F5A)];
      default:
        return const [Color(0xFF6B4FD8), Color(0xFF2B1F5A)];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(section.title),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onAdd,
        icon: const Icon(Icons.add),
        label: const Text('Тест'),
      ),
      body: section.tests.isEmpty
          ? const Center(
              child: Text(
                'Тестов пока нет',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final crossAxisCount = width < 460
                    ? 1
                    : width >= 1100
                    ? 4
                    : width >= 760
                    ? 3
                    : 2;

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 246,
                  ),
                  itemCount: section.tests.length,
                  itemBuilder: (context, i) {
                    final t = section.tests[i];
                    return _TestTile(
                      title: t.title,
                      cover: _testCover(t),
                      onTap: () => onEdit(t),
                      onResults: () => onResults(t),
                      onEdit: () => onEdit(t),
                      onDelete: () => onDelete(t),
                    );
                  },
                );
              },
            ),
    );
  }
}

class _TestTile extends StatelessWidget {
  final String title;
  final _CourseCover cover;
  final VoidCallback onTap;
  final VoidCallback onResults;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TestTile({
    required this.title,
    required this.cover,
    required this.onTap,
    required this.onResults,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: cover.colors,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -30,
                    top: -30,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Positioned(
                    left: -20,
                    bottom: -40,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Center(
                    child: Icon(
                      cover.icon,
                      color: Colors.white.withValues(alpha: 0.9),
                      size: 44,
                    ),
                  ),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Row(
                      children: [
                        _TileAction(
                          icon: Icons.bar_chart_rounded,
                          tooltip: 'Результаты',
                          onTap: onResults,
                        ),
                        const SizedBox(width: 6),
                        _TileAction(
                          icon: Icons.edit_outlined,
                          tooltip: 'Редактировать',
                          onTap: onEdit,
                        ),
                        const SizedBox(width: 6),
                        _TileAction(
                          icon: Icons.delete_outline,
                          tooltip: 'Удалить',
                          color: AppColors.error,
                          onTap: onDelete,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

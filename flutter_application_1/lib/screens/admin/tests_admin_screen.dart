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
        final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/sections?role=$role'));
        if (res.statusCode != 200) continue;
        final sections = ((jsonDecode(res.body)['sections'] ?? []) as List).cast<Map<String, dynamic>>();
        for (final s in sections) {
          final id = s['id'] as int;
          final testsRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/tests?section_id=$id'));
          final tests = testsRes.statusCode == 200
              ? ((jsonDecode(testsRes.body)['tests'] ?? []) as List).cast<Map<String, dynamic>>()
              : <Map<String, dynamic>>[];
          all.add(_Section(
            id: id,
            title: s['title'].toString(),
            role: s['role'].toString(),
            tests: tests
                .map((t) => _TestItem(id: t['id'] as int, title: t['title'].toString()))
                .toList(),
          ));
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

  List<_Section> get _visible {
    if (_roleFilter == 'Все') return _sections;
    return _sections.where((s) => s.role == _roleFilter).toList();
  }

  Future<void> _createSection() async {
    final title = TextEditingController();
    var role = 'Официант';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Новый раздел'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: title, decoration: const InputDecoration(labelText: 'Название')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Роль'),
                items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                onChanged: (v) => setLocal(() => role = v ?? role),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Создать')),
          ],
        ),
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
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Раздел'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: title, decoration: const InputDecoration(labelText: 'Название')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Роль'),
                items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                onChanged: (v) => setLocal(() => role = v ?? role),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Сохранить')),
          ],
        ),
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
    final ok = await _confirm('Удалить раздел «${section.title}» и все его тесты?');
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
                final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/tests/${existing.id}'));
                if (res.statusCode != 200) return <_QuestionDraft>[];
                final body = jsonDecode(res.body) as Map<String, dynamic>;
                final qs = (body['questions'] ?? []) as List;
                return qs.map((q) {
                  final item = q as Map<String, dynamic>;
                  final opts = ((item['options'] ?? []) as List).map((e) => e.toString()).toList();
                  return _QuestionDraft(
                    text: item['question'].toString(),
                    options: opts.isEmpty ? ['', ''] : opts,
                    correct: item['correct_index'] is int ? item['correct_index'] as int : 0,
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
    final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/tests/${test.id}/results'));
    if (!mounted) return;
    final items = res.statusCode == 200
        ? ((jsonDecode(res.body)['results'] ?? []) as List).cast<Map<String, dynamic>>()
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
                        trailing: Text(passed ? 'Зачёт' : 'Не зачёт',
                            style: TextStyle(color: passed ? AppColors.success : AppColors.error, fontWeight: FontWeight.w700)),
                      );
                    }).toList(),
                  ),
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Закрыть'))],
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
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Удалить')),
        ],
      ),
    );
    return ok == true;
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
                            child: Text('Курсы', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                          ),
                          Text('${_visible.length} разделов',
                              style: TextStyle(color: theme.textTheme.bodySmall?.color)),
                        ],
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
                          ? const Center(child: Text('Разделов пока нет'))
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                              itemCount: _visible.length,
                              itemBuilder: (context, i) => _sectionCard(_visible[i]),
                            ),
                    ),
                  ],
                ),
    );
  }

  Widget _sectionCard(_Section section) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => _SectionDetail(
            section: section,
            onAdd: () => _editTest(section: section),
            onEdit: (t) => _editTest(section: section, existing: t),
            onDelete: _deleteTest,
            onResults: _showResults,
          )));
          _load();
        },
        child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(section.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${section.role} · ${section.tests.length} тестов', style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: theme.textTheme.bodySmall?.color),
          ],
        ),
      ),
      ),
    );
  }

  Widget _sectionCardUnused(_Section section) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(section.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(section.role, style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Добавить тест',
                  onPressed: () => _editTest(section: section),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                IconButton(
                  tooltip: 'Изменить',
                  onPressed: () => _renameSection(section),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Удалить',
                  onPressed: () => _deleteSection(section),
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                ),
              ],
            ),
            if (section.tests.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 4, 8, 8),
                child: Text('Тестов нет', style: TextStyle(color: theme.textTheme.bodySmall?.color)),
              )
            else
              ...section.tests.map((t) => ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    dense: true,
                    leading: const Icon(Icons.quiz_outlined, size: 20),
                    title: Text(t.title),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Результаты',
                          icon: const Icon(Icons.bar_chart, size: 18),
                          onPressed: () => _showResults(t),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _editTest(section: section, existing: t),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                          onPressed: () => _deleteTest(t),
                        ),
                      ],
                    ),
                  )),
          ],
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
  _Section({required this.id, required this.title, required this.role, required this.tests});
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
  _QuestionDraft({required String text, required List<String> options, required this.correct})
      : text = TextEditingController(text: text),
        options = options.map((e) => TextEditingController(text: e)).toList();

  Map<String, dynamic> toJson() => {
        'question': text.text.trim(),
        'options': options.map((e) => e.text.trim()).where((e) => e.isNotEmpty).toList(),
        'correct_index': correct,
      };
}

class _TestDraft {
  final String title;
  final List<_QuestionDraft> questions;
  final bool isAttestation;
  _TestDraft({required this.title, required this.questions, this.isAttestation = false});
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
        .map((q) => _QuestionDraft(text: q.text.text, options: q.options.map((c) => c.text).toList(), correct: q.correct))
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
      title: Text(widget.initialTitle.isEmpty ? 'Новый тест' : 'Редактировать тест'),
      content: SizedBox(
        width: 520,
        child: _loading
            ? const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: _title, decoration: const InputDecoration(labelText: 'Название теста')),
                    const SizedBox(height: 12),
                    ..._questions.asMap().entries.map((e) => _questionCard(e.key, e.value)),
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
            Switch(value: _attestation, onChanged: (v) => setState(() => _attestation = v)),
          ],
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
        ElevatedButton(
          onPressed: () {
            final title = _title.text.trim();
            if (title.isEmpty) return;
            final clean = _questions
                .where((q) => q.text.text.trim().isNotEmpty && q.options.where((o) => o.text.trim().isNotEmpty).length >= 2)
                .toList();
            Navigator.pop(context, _TestDraft(title: title, questions: clean, isAttestation: _attestation));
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
            child: Column(children: q.options.asMap().entries.map((e) {
            return Row(
              children: [
                Radio<int>(
                  value: e.key,
                ),
                Expanded(
                  child: TextField(
                    controller: e.value,
                    decoration: InputDecoration(labelText: 'Вариант ${e.key + 1}'),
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
          }).toList()),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => q.options.add(TextEditingController())),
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
  const _SectionDetail({required this.section, required this.onAdd, required this.onEdit, required this.onDelete, required this.onResults});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(section.title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onAdd,
        icon: const Icon(Icons.add),
        label: const Text('Тест'),
      ),
      body: section.tests.isEmpty
          ? const Center(child: Text('Тестов пока нет'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              children: section.tests.map((t) => Card(
                child: ListTile(
                  title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.bar_chart), onPressed: () => onResults(t)),
                      IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => onEdit(t)),
                      IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.error), onPressed: () => onDelete(t)),
                    ],
                  ),
                ),
              )).toList(),
            ),
    );
  }
}

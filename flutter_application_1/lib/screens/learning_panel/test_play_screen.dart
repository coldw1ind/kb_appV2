import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/api/auth_state.dart';
import 'package:flutter_application_1/theme/app_colors.dart';

class TestPlayScreen extends StatefulWidget {
  final int testId;
  final String title;
  const TestPlayScreen({super.key, required this.testId, required this.title});

  @override
  State<TestPlayScreen> createState() => _TestPlayScreenState();
}

class _TestPlayScreenState extends State<TestPlayScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _questions = [];
  final List<int?> _answers = [];
  int _index = 0;
  bool _submitting = false;
  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/tests/${widget.testId}/play'));
      if (res.statusCode != 200) {
        setState(() {
          _error = 'Не удалось открыть тест';
          _loading = false;
        });
        return;
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final qs = ((body['questions'] ?? []) as List).cast<Map<String, dynamic>>();
      setState(() {
        _questions = qs;
        _answers
          ..clear()
          ..addAll(List<int?>.filled(qs.length, null));
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Нет связи';
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    if (_answers.any((a) => a == null)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ответь на все вопросы')));
      return;
    }
    setState(() => _submitting = true);
    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/tests/${widget.testId}/submit'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': AuthState.id,
          'answers': _answers,
        }),
      );
      if (res.statusCode == 200) {
        setState(() => _result = jsonDecode(res.body) as Map<String, dynamic>);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Не удалось отправить')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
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
      body: _loading
          ? Center(child: CircularProgressIndicator(color: context.club.accent))
          : _error != null
              ? Center(child: Text(_error!))
              : _questions.isEmpty
                  ? const Center(child: Text('В тесте пока нет вопросов'))
                  : _result != null
                      ? _resultView()
                      : _questionView(),
    );
  }

  Widget _questionView() {
    final q = _questions[_index];
    final options = ((q['options'] ?? []) as List).map((e) => e.toString()).toList();
    final selected = _answers[_index];
    final last = _index == _questions.length - 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Вопрос ${_index + 1} из ${_questions.length}',
              style: TextStyle(color: context.club.textMuted)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (_index + 1) / _questions.length,
              minHeight: 6,
              color: context.club.accent,
              backgroundColor: context.club.line,
            ),
          ),
          const SizedBox(height: 20),
          Text(q['question'].toString(),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, height: 1.25, fontFamily: "Roboto")),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.separated(
              itemCount: options.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final on = selected == i;
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _answers[_index] = i),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: on ? context.club.accent.withValues(alpha: 0.12) : context.club.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: on ? context.club.accent : context.club.line),
                    ),
                    child: Text(options[i], style: TextStyle(fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
                  ),
                );
              },
            ),
          ),
          Row(
            children: [
              if (_index > 0)
                OutlinedButton(
                  onPressed: () => setState(() => _index--),
                  child: const Text('Назад'),
                ),
              const Spacer(),
              ElevatedButton(
                onPressed: _submitting
                    ? null
                    : () {
                        if (last) {
                          _submit();
                        } else {
                          setState(() => _index++);
                        }
                      },
                child: Text(last ? (_submitting ? 'Отправка…' : 'Завершить') : 'Дальше'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resultView() {
    final score = _result!['score'] ?? 0;
    final total = _result!['total'] ?? 0;
    final passed = _result!['passed'] == true;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(passed ? Icons.check_circle : Icons.refresh, size: 72, color: passed ? context.club.success : context.club.warning),
            const SizedBox(height: 16),
            Text(passed ? 'Зачёт' : 'Пока не зачёт',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, fontFamily: "Roboto")),
            const SizedBox(height: 8),
            Text('$score из $total', style: TextStyle(fontSize: 18, color: context.club.textMuted)),
            const SizedBox(height: 6),
            Text('Нужно 70% правильных', style: TextStyle(color: context.club.textHint, fontSize: 13)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Готово'),
            ),
          ],
        ),
      ),
    );
  }
}

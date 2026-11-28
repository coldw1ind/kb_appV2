import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/api/auth_state.dart';

class WishesScreen extends StatefulWidget {
  const WishesScreen({super.key});

  @override
  State<WishesScreen> createState() => _WishesScreenState();
}

class _WishesScreenState extends State<WishesScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _period;
  // date -> {type, start, end}
  Map<String, Map<String, String>> _wishes = {};
  DateTime _focused = DateTime.now();
  DateTime _selected = DateTime.now();

  TimeOfDay _start = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 18, minute: 0);

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _key(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  TimeOfDay? _parse(String? s) {
    if (s == null || s.isEmpty || s == 'null') return null;
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(s);
    if (m == null) return null;
    return TimeOfDay(hour: int.parse(m.group(1)!), minute: int.parse(m.group(2)!));
  }

  Future<void> _load() async {
    final userId = AuthState.id;
    if (userId == null) {
      setState(() {
        _error = 'Сначала войди';
        _loading = false;
      });
      return;
    }
    try {
      final periodRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/periods/current'));
      final period = (jsonDecode(periodRes.body) as Map)['period'];
      if (period == null) {
        setState(() {
          _period = null;
          _loading = false;
        });
        return;
      }
      final id = period['id'];
      final wishesRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/wishes?period_id=$id&user_id=$userId'),
      );
      final rows = ((jsonDecode(wishesRes.body)['wishes'] ?? []) as List);
      final mapped = <String, Map<String, String>>{};
      for (final row in rows) {
        final item = row as Map<String, dynamic>;
        final date = item['wish_date'].toString().substring(0, 10);
        mapped[date] = {
          'type': item['wish_type'].toString(),
          'start': (item['start_time'] ?? '').toString(),
          'end': (item['end_time'] ?? '').toString(),
        };
      }
      if (!mounted) return;
      setState(() {
        _period = period as Map<String, dynamic>;
        _wishes = mapped;
        _loading = false;
        final sel = mapped[_key(_selected)];
        if (sel != null) {
          _start = _parse(sel['start']) ?? _start;
          _end = _parse(sel['end']) ?? _end;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Не удалось загрузить';
          _loading = false;
        });
      }
    }
  }

  Future<void> _setWish(DateTime day, String type) async {
    final period = _period;
    final userId = AuthState.id;
    if (period == null || userId == null) return;
    if (period['status'] != 'collecting') return;
    final key = _key(day);
    setState(() {
      _wishes[key] = {
        'type': type,
        'start': type == 'off' ? '' : _fmt(_start),
        'end': type == 'off' ? '' : _fmt(_end),
      };
    });
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/wishes'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'period_id': period['id'],
        'user_id': userId,
        'wish_date': key,
        'wish_type': type,
        if (type != 'off') 'start_time': _fmt(_start),
        if (type != 'off') 'end_time': _fmt(_end),
      }),
    );
    if (response.statusCode != 200 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не сохранилось')),
      );
    }
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() => isStart ? _start = picked : _end = picked);
    // Re-save current wish with new time if already set
    final current = _wishes[_key(_selected)];
    if (current != null && current['type'] != 'off') {
      await _setWish(_selected, current['type']!);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(body: Center(child: Text(_error!)));
    }
    if (_period == null) {
      return const Scaffold(body: Center(child: Text('Набор пожеланий закрыт')));
    }

    final start = DateTime.parse(_period!['start_date'].toString());
    final end = DateTime.parse(_period!['end_date'].toString());
    final open = _period!['status'] == 'collecting';
    final selected = _wishes[_key(_selected)];
    final selectedType = selected?['type'];

    return Scaffold(
      appBar: AppBar(title: Text(_period!['title'].toString())),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(open ? 'Отметь дни и время' : 'Набор закрыт, правки смотрит менеджер'),
          const SizedBox(height: 8),
          TableCalendar(
            firstDay: start,
            lastDay: end,
            focusedDay: _focused,
            selectedDayPredicate: (day) => isSameDay(day, _selected),
            onDaySelected: (selected, focused) {
              setState(() {
                _selected = selected;
                _focused = focused;
                final w = _wishes[_key(selected)];
                if (w != null) {
                  _start = _parse(w['start']) ?? const TimeOfDay(hour: 10, minute: 0);
                  _end = _parse(w['end']) ?? const TimeOfDay(hour: 18, minute: 0);
                }
              });
            },
            eventLoader: (day) {
              final type = _wishes[_key(day)]?['type'];
              return type == null ? [] : [type];
            },
            headerStyle: const HeaderStyle(formatButtonVisible: false),
          ),
          const SizedBox(height: 16),
          Text('Выбран ${_key(_selected)}'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: open ? () => _pickTime(true) : null,
                  child: Text('С ${_fmt(_start)}'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: open ? () => _pickTime(false) : null,
                  child: Text('До ${_fmt(_end)}'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Хочу'),
                selected: selectedType == 'want',
                onSelected: open ? (_) => _setWish(_selected, 'want') : null,
              ),
              ChoiceChip(
                label: const Text('Могу'),
                selected: selectedType == 'can',
                onSelected: open ? (_) => _setWish(_selected, 'can') : null,
              ),
              ChoiceChip(
                label: const Text('Не могу'),
                selected: selectedType == 'off',
                onSelected: open ? (_) => _setWish(_selected, 'off') : null,
              ),
            ],
          ),
          if (selectedType == 'want' || selectedType == 'can')
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('Время: ${_fmt(_start)} – ${_fmt(_end)}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

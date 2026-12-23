import 'shift_time_dialog.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/api/auth_state.dart';
import 'package:flutter_application_1/screens/calendar/manager_schedule_screen.dart';
import 'package:flutter_application_1/theme/app_colors.dart';
import 'package:flutter_application_1/widgets/app_card.dart';

class CalendarScreen extends StatefulWidget {
  final VoidCallback onSwitchToWeek;

  const CalendarScreen({
    super.key,
    required this.onSwitchToWeek,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  Map<DateTime, List<Map<String, String>>> _events = {};
  Map<String, Map<String, String>> _wishes = {};
  Map<String, dynamic>? _period;
  List<Map<String, dynamic>> _incoming = [];
  bool _loading = true;

  DateTime _selectedDate = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  final DateTime _firstDate = DateTime(2024);
  final DateTime _lastDate = DateTime(2030);

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _key(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final shiftsRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/shifts'));
      final peopleRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/employees'));
      final periodRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/periods/current'));

      final barById = <String, String>{};
      if (peopleRes.statusCode == 200) {
        final people = jsonDecode(peopleRes.body) as Map<String, dynamic>;
        for (final row in (people['employees'] ?? []) as List<dynamic>) {
          final item = row as Map<String, dynamic>;
          barById['${item['id']}'] = (item['bar'] ?? '').toString();
        }
      }

      final mapped = <DateTime, List<Map<String, String>>>{};
      if (shiftsRes.statusCode == 200) {
        final body = jsonDecode(shiftsRes.body) as Map<String, dynamic>;
        final myBar = AuthState.bar;
        final myId = '${AuthState.id}';
        for (final row in (body['shifts'] ?? []) as List<dynamic>) {
          final item = row as Map<String, dynamic>;
          final userId = '${item['user_id']}';
          if (myBar.isNotEmpty && barById[userId] != myBar) continue;
          final parsed = DateTime.parse(item['date'].toString());
          final key = DateTime.utc(parsed.year, parsed.month, parsed.day);
          mapped.putIfAbsent(key, () => []);
          final entry = {
            'time': item['time'].toString(),
            'role': item['role'].toString(),
            'name': item['name'].toString(),
            'mine': userId == myId ? '1' : '0',
          };
          final sig = '$userId|${item['time']}|${item['role']}';
          final already = mapped[key]!.any((e) =>
              '$userId|${e['time']}|${e['role']}' == sig ||
              (e['name'] == entry['name'] &&
                  e['time'] == entry['time'] &&
                  e['role'] == entry['role']));
          if (!already) mapped[key]!.add(entry);
        }
      }

      final wishes = <String, Map<String, String>>{};
      if (periodRes.statusCode == 200 && AuthState.id != null) {
        final period = (jsonDecode(periodRes.body) as Map)['period'];
        if (period != null) {
          final wishesRes = await http.get(Uri.parse(
            '${ApiConfig.baseUrl}/wishes?period_id=${period['id']}&user_id=${AuthState.id}',
          ));
          if (wishesRes.statusCode == 200) {
            final rows = (jsonDecode(wishesRes.body)['wishes'] ?? []) as List;
            for (final row in rows) {
              final item = row as Map<String, dynamic>;
              wishes[item['wish_date'].toString().substring(0, 10)] = {
                'type': item['wish_type'].toString(),
                'start': (item['start_time'] ?? '').toString(),
                'end': (item['end_time'] ?? '').toString(),
              };
            }
          }
        }
      }

      var incoming = <Map<String, dynamic>>[];
      final swapsRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/swaps?user_id=${AuthState.id}'));
      if (swapsRes.statusCode == 200) {
        final rows = (jsonDecode(swapsRes.body)['swaps'] ?? []) as List;
        incoming = rows
            .cast<Map<String, dynamic>>()
            .where((s) => s['to_user'] == AuthState.id && s['status'] == 'requested')
            .toList();
      }
      if (!mounted) return;
      setState(() {
        _events = mapped;
        _wishes = wishes;
        _incoming = incoming;
        _period = (jsonDecode(periodRes.body) as Map)['period'] as Map<String, dynamic>?;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, String>> _getEventsForDay(DateTime day) {
    final key = DateTime.utc(day.year, day.month, day.day);
    return _events[key] ?? [];
  }

  Future<void> _setWish(String type, {String? start, String? end}) async {
    final userId = AuthState.id;
    if (userId == null) return;

    final today = DateTime.now();
    final startDate = DateTime(today.year, today.month, today.day);
    final endDate = startDate.add(const Duration(days: 60));
    final date = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    if (date.isBefore(startDate) || date.isAfter(endDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Можно отметить только ближайшие 60 дней')),
      );
      return;
    }

    final key = _key(_selectedDate);
    setState(() => _wishes[key] = {'type': type, 'start': start ?? '', 'end': end ?? ''});

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/wishes'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'wish_date': key,
        'wish_type': type,
        'period_id': 0,
        'start_time': start,
        'end_time': end,
      }),
    );
    if (!mounted) return;
    if (response.statusCode != 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не сохранилось')),
      );
    }
  }

  Future<void> _takeShift() async {
    final times = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => const ShiftTimeDialog(),
    );
    if (times == null) return;
    await _setWish('want', start: times['start'], end: times['end']);
  }

  String _statusLabel() {
    final key = _key(_selectedDate);
    final wish = _wishes[key];
    final mine = _getEventsForDay(_selectedDate).where((e) => e['mine'] == '1').toList();
    if (mine.isEmpty && wish != null) return 'Отправил';
    if (mine.isNotEmpty && wish == null) return 'Смена стоит';
    if (mine.isNotEmpty && wish != null) {
      final time = mine.first['time'] ?? '';
      final ws = wish['start'] ?? '';
      final we = wish['end'] ?? '';
      if (ws.isNotEmpty && time.contains(ws) && time.contains(we)) return 'Принято';
      return 'Изменено';
    }
    return 'Свободно';
  }

  // ← ИЗМЕНЕНО: теперь открывает красивый диалог _SwapEmployeeDialog
  Future<void> _askSwap() async {
    final peopleRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/employees'));
    final people = ((jsonDecode(peopleRes.body)['employees'] ?? []) as List)
        .cast<Map<String, dynamic>>();
    final others = people.where((p) => p['id'] != AuthState.id).toList();
    if (!mounted || others.isEmpty) return;

    final to = await showDialog<int>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => _SwapEmployeeDialog(
        employees: others,
        date: _key(_selectedDate),
      ),
    );
    if (to == null) return;

    await http.post(
      Uri.parse('${ApiConfig.baseUrl}/swaps'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'from_user': AuthState.id,
        'to_user': to,
        'date': _key(_selectedDate),
      }),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Запрос на обмен отправлен')),
      );
    }
  }

  Color? _wishColor(String? type) {
    switch (type) {
      case 'want':
        return Colors.orange;
      case 'can':
        return Colors.green;
      case 'off':
        return Colors.redAccent;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = _getEventsForDay(_selectedDate);
    final textTheme = Theme.of(context).textTheme;
    final selectedWish = _wishes[_key(_selectedDate)]?['type'];
    final statusLabel = _statusLabel();

    final status = _period?['status'];
    final canAssemble = AuthState.role == 'Управляющий'
        ? status == 'director_review'
        : AuthState.role == 'Менеджер' && status != 'director_review' && status != 'published';

    final today = DateTime.now();
    final selected = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    final isPast = selected.isBefore(DateTime(today.year, today.month, today.day));
    final mineToday = _getEventsForDay(_selectedDate).any((e) => e['mine'] == '1');

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(top: 22),
        children: [
          TableCalendar(
            focusedDay: _focusedDay,
            firstDay: _firstDate,
            lastDay: _lastDate,
            selectedDayPredicate: (day) => isSameDay(_selectedDate, day),
            eventLoader: (day) {
              final wish = _wishes[_key(day)];
              return wish == null ? _getEventsForDay(day) : [wish];
            },
            onDaySelected: (selected, focused) {
              setState(() {
                _selectedDate = selected;
                _focusedDay = focused;
              });
            },
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              headerPadding: EdgeInsets.only(top: 0, bottom: 4),
              leftChevronPadding: EdgeInsets.zero,
              rightChevronPadding: EdgeInsets.zero,
            ),
            daysOfWeekHeight: 24,
            rowHeight: 44,
            calendarStyle: CalendarStyle(
              // Keep both ends of the selection animation circular.
              defaultDecoration: const BoxDecoration(shape: BoxShape.circle),
              weekendDecoration: const BoxDecoration(shape: BoxShape.circle),
              outsideDecoration: const BoxDecoration(shape: BoxShape.circle),
              selectedDecoration: BoxDecoration(
                color: context.club.accent,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: context.club.accent.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              markerDecoration: BoxDecoration(
                color: context.club.accent,
                shape: BoxShape.circle,
              ),
            ),
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (context, date, _) {
                final events = _getEventsForDay(date);
                final mine = events.any((e) => e['mine'] == '1');
                if (!mine) return null;
                return Center(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: context.club.accent.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${date.day}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                );
              },
              markerBuilder: (context, date, events) {
                final type = _wishes[_key(date)]?['type'];
                final color = _wishColor(type);
                if (color == null) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(top: 5),
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                );
              },
            ),
          ),

          if (_incoming.isNotEmpty)
            ..._incoming.map((s) => ListTile(
                  title: Text('${s['from_name']} просит отдать смену'),
                  subtitle: Text(s['date'].toString()),
                  trailing: TextButton(
                    onPressed: () async {
                      await http.post(Uri.parse('${ApiConfig.baseUrl}/swaps/${s['id']}/accept'));
                      _load();
                    },
                    child: const Text('Согласен'),
                  ),
                )),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_key(_selectedDate)} · ${isPast ? 'Прошло' : statusLabel}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: (isPast || selectedWish == 'want' || mineToday)
                              ? null
                              : _takeShift,
                          child: Text(
                            isPast ? 'Прошло' : mineToday ? statusLabel : 'Взять смену',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _askSwap,
                          child: const Text('Обменять'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (events.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'В этот день утверждённых смен нет',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            )
          else
            ...events.map((event) {
              final mine = event['mine'] == '1';
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: AppCard(
                  child: Text(
                    mine
                        ? '${event['time']}  ${event['role']} — ${event['name']} (вы)'
                        : '${event['time']}  ${event['role']} — ${event['name']}',
                  ),
                ),
              );
            }),
          if (canAssemble)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ManagerScheduleScreen(),
                      ),
                    ).then((_) => _load());
                  },
                  icon: const Icon(Icons.edit_calendar_outlined, size: 20),
                  label: const Text('Сборка графика'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ← НОВЫЙ ВИДЖЕТ: диалог выбора сотрудника в стиле ShiftTimeDialog
class _SwapEmployeeDialog extends StatelessWidget {
  final List<Map<String, dynamic>> employees;
  final String date;

  const _SwapEmployeeDialog({
    required this.employees,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        decoration: BoxDecoration(
          color: context.club.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: context.club.line),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Заголовок с иконкой — как в ShiftTimeDialog
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: context.club.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.swap_horiz_rounded,
                    color: context.club.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Кому отдать смену',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: context.club.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              date,
              style: TextStyle(
                color: context.club.textMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),

            // Список сотрудников столбиком
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: employees.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final p = employees[i];
                  final name = (p['username'] ?? p['name'] ?? 'Сотрудник').toString();
                  final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
                  final role = (p['employee_role'] ?? p['role'] ?? '').toString();
                  return Material(
                    color: context.club.background,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.pop(context, p['id'] as int),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18, foregroundImage:p['avatar']==null?null:NetworkImage("${ApiConfig.baseUrl}${p['avatar']}"),
                              backgroundColor:
                                  context.club.accent.withValues(alpha: 0.14),
                              child: Text(
                                initial,
                                style: TextStyle(
                                  color: context.club.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                      color: context.club.text,
                                    ),
                                  ),
                                  if (role.isNotEmpty)
                                    Text(
                                      role,
                                      style: TextStyle(
                                        color: context.club.textMuted,
                                        fontSize: 12,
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
                },
              ),
            ),

            const SizedBox(height: 14),

            // Кнопка «Отмена» в стиле диалога времени
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, null),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: context.club.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text('Отмена'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
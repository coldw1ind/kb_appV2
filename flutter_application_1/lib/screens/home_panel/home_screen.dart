import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/api/auth_state.dart';
import 'package:flutter_application_1/theme/app_colors.dart';
import 'package:flutter_application_1/screens/reglog_panel/login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  Map<String, dynamic>? _nextShift;
  int _lessonsDone = 0;
  int _lessonsTotal = 0;
  List<Map<String, dynamic>> _today = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = AuthState.id;
    if (userId == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      final shiftsRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/shifts'));
      final coursesRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/courses?user_id=$userId'));
      final peopleRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/employees'));

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final todayKey = '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      final barById = <int, String>{};
      if (peopleRes.statusCode == 200) {
        final body = jsonDecode(peopleRes.body) as Map<String, dynamic>;
        for (final row in (body['employees'] ?? []) as List<dynamic>) {
          final item = row as Map<String, dynamic>;
          final id = item['id'];
          if (id is int) barById[id] = (item['bar'] ?? '').toString();
        }
      }

      Map<String, dynamic>? next;
      final todayList = <Map<String, dynamic>>[];
      if (shiftsRes.statusCode == 200) {
        final body = jsonDecode(shiftsRes.body) as Map<String, dynamic>;
        for (final row in (body['shifts'] ?? []) as List<dynamic>) {
          final item = row as Map<String, dynamic>;
          final rawId = item['user_id'];
          final shiftUserId = rawId is int ? rawId : int.tryParse('$rawId');
          final parsed = DateTime.parse(item['date'].toString());
          final day = DateTime(parsed.year, parsed.month, parsed.day);
          final dateKey = item['date'].toString().substring(0, 10);
          final sameBar = AuthState.bar.isEmpty || barById[shiftUserId] == AuthState.bar;

          if (shiftUserId == userId && !day.isBefore(today) && next == null) next = item;
          if (dateKey == todayKey && sameBar) todayList.add(item);
        }
      }

      var done = 0;
      var total = 0;
      if (coursesRes.statusCode == 200) {
        final body = jsonDecode(coursesRes.body) as Map<String, dynamic>;
        for (final row in (body['courses'] ?? []) as List<dynamic>) {
          final item = row as Map<String, dynamic>;
          done += (item['lessons_done'] as num?)?.toInt() ?? 0;
          total += (item['lessons_total'] as num?)?.toInt() ?? 0;
        }
      }

      setState(() {
        _nextShift = next;
        _today = todayList;
        _lessonsDone = done;
        _lessonsTotal = total;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = AuthState.username.isEmpty ? 'коллега' : AuthState.username;
    final role = AuthState.role.isEmpty ? 'сотрудник' : AuthState.role;
    final bar = AuthState.bar.isEmpty ? 'бар не выбран' : AuthState.bar;
    final progress = _lessonsTotal == 0 ? 0.0 : _lessonsDone / _lessonsTotal;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F5),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
              children: [
                const SizedBox(height: 8),
                Text(
                  'Привет, $name',
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                    color: Color(0xFF2C221E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$role • $bar',
                  style: const TextStyle(color: Color(0xFF8A7A72), fontSize: 15),
                ),
                const SizedBox(height: 28),

                // Ближайшая смена
                Container(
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
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8EDE8),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.calendar_today_rounded, color: Color(0xFFE07A5F), size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Ближайшая смена', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                            const SizedBox(height: 4),
                            Text(
                              _nextShift == null ? 'Смен пока нет' : '${_nextShift!['date']}\n${_nextShift!['time']}',
                              style: TextStyle(
                                fontSize: _nextShift == null ? 14 : 15,
                                color: _nextShift == null ? const Color(0xFF8A7A72) : const Color(0xFF2C221E),
                                fontWeight: _nextShift == null ? FontWeight.normal : FontWeight.w600,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Сегодня в смене
                Container(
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8EDE8),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.people_outline_rounded, color: Color(0xFFE07A5F), size: 22),
                          ),
                          const SizedBox(width: 14),
                          const Text('Сегодня в смене', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_today.isEmpty)
                        const Text('Сегодня в твоём баре никто не стоит', style: TextStyle(color: Color(0xFF8A7A72)))
                      else
                        ..._today.map((item) {
                          final isMe = item['user_id'] == AuthState.id;
                          final title = isMe ? '${item['name']} (вы)' : '${item['name']}';
                          final initial = title.isNotEmpty ? title[0].toUpperCase() : '?';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: const Color(0xFFF8EDE8),
                                  child: Text(initial, style: const TextStyle(color: Color(0xFFE07A5F), fontWeight: FontWeight.w700)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w500))),
                                Text('${item['time']}', style: const TextStyle(color: Color(0xFF8A7A72), fontSize: 13)),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Обучение
                Container(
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8EDE8),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.menu_book_rounded, color: Color(0xFFE07A5F), size: 22),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Text('Обучение', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          ),
                          Text('$_lessonsDone из $_lessonsTotal', style: const TextStyle(color: Color(0xFFE07A5F), fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: const Color(0xFFF0E8E2),
                          color: const Color(0xFFE07A5F),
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

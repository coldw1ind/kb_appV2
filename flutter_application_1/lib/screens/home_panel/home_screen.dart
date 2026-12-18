import 'package:flutter_application_1/widgets/club.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/api/auth_state.dart';
import 'package:flutter_application_1/theme/app_colors.dart';
import 'notifications_screen.dart';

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
  List<Map<String, dynamic>> _posts = [];
  int _unread = 0;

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
      final shiftsRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/shifts'),
      );
      final coursesRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/courses?user_id=$userId'),
      );
      final peopleRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/employees'),
      );
      final newsRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/news'));
      final notifRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/notifications?user_id=$userId'),
      );

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final todayKey =
          '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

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
          final sameBar =
              AuthState.bar.isEmpty || barById[shiftUserId] == AuthState.bar;

          if (shiftUserId == userId && !day.isBefore(today) && next == null) {
            next = item;
          }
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

      var posts = <Map<String, dynamic>>[];
      if (newsRes.statusCode == 200) {
        final nb = jsonDecode(newsRes.body) as Map<String, dynamic>;
        posts = ((nb['posts'] ?? []) as List).cast<Map<String, dynamic>>();
      }
      var unread = 0;
      if (notifRes.statusCode == 200) {
        final rows = (jsonDecode(notifRes.body)['notifications'] ?? []) as List;
        unread = rows.where((n) => (n as Map)['read'] != true).length;
      }
      if (!mounted) return;
      setState(() {
        _nextShift = next;
        _today = todayList;
        _lessonsDone = done;
        _lessonsTotal = total;
        _posts = posts;
        _unread = unread;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = AuthState.username.isEmpty ? 'коллега' : AuthState.username;
    final role = AuthState.role.isEmpty ? 'сотрудник' : AuthState.role;
    final bar = AuthState.bar.isEmpty ? 'бар не выбран' : AuthState.bar;
    final progress = _lessonsTotal == 0 ? 0.0 : _lessonsDone / _lessonsTotal;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            )
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                children: [
                  ClubBanner(
                    'Привет, $name!',
                    '$role · $bar',
                    action: IconButton.filledTonal(
                      tooltip: 'Уведомления',
                      icon: Badge(
                        isLabelVisible: _unread > 0,
                        backgroundColor: AppColors.accent,
                        child: const Icon(Icons.notifications_none_rounded),
                      ),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NotificationsScreen(),
                          ),
                        );
                        if (mounted) _load();
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Новости',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  if (_posts.isEmpty)
                    const _Card(
                      child: Text(
                        'Пока нет новостей',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  else
                    ..._posts
                        .take(3)
                        .map(
                          (p) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _Card(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p['title'].toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    p['body'].toString(),
                                    style: const TextStyle(height: 1.35),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                  const SizedBox(height: 16),

                  // Ближайшая смена
                  _Card(
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.calendar_today_rounded,
                            color: AppColors.accent,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Ближайшая смена',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  color: AppColors.text,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _nextShift == null
                                    ? 'Смен пока нет'
                                    : '${_nextShift!['date']}\n${_nextShift!['time'] ?? ''}',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: _nextShift == null
                                      ? AppColors.textMuted
                                      : AppColors.text,
                                  fontWeight: FontWeight.w500,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.textHint,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Сегодня в смене
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.accentSoft.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.people_outline_rounded,
                                color: AppColors.accentSoft,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Text(
                                'Сегодня в смене',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            if (_today.isNotEmpty)
                              Text(
                                '${_today.length}',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (_today.isEmpty)
                          const Text(
                            'На сегодня смены не назначены',
                            style: TextStyle(color: AppColors.textMuted),
                          )
                        else
                          ..._today.take(3).map((item) {
                            final isMe = item['user_id'] == AuthState.id;
                            final title = isMe
                                ? '${item['name']} (вы)'
                                : '${item['name'] ?? 'Коллега'}';
                            final initial = title.isNotEmpty
                                ? title[0].toUpperCase()
                                : '?';
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: AppColors.accent
                                        .withValues(alpha: 0.12),
                                    child: Text(
                                      initial,
                                      style: const TextStyle(
                                        color: AppColors.accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.success.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'в смене',
                                      style: TextStyle(
                                        color: AppColors.success,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        if (_today.length > 3)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {},
                              child: const Text('Посмотреть всю смену'),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Обучение
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.menu_book_rounded,
                                color: AppColors.success,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Text(
                                'Обучение',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            if (_lessonsTotal > 0)
                              Text(
                                '$_lessonsDone из $_lessonsTotal',
                                style: const TextStyle(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: AppColors.progressBg,
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Твой прогресс по урокам',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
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

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.subtle,
      ),
      child: child,
    );
  }
}

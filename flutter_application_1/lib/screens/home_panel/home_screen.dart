import '../../theme/liquid.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import '../../theme/theme_controller.dart';
import '../../knowledge/workspace.dart';
import 'package:image_picker/image_picker.dart';
import '../learning_panel/test_play_screen.dart';
import 'package:flutter_application_1/widgets/club.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/api/auth_state.dart';
import 'package:flutter_application_1/theme/app_colors.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onCalendar});
  final VoidCallback? onCalendar;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  Map<String, dynamic>? _nextShift;
  int _coursesDone = 0;
  int _coursesTotal = 0;
  List<Map<String, dynamic>> _today = [];
  List<Map<String, dynamic>> _posts = [];
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Map<int, String> photos = {};
  List<Map<String, dynamic>> tests = [];
  bool allTests = false, allTeam = false, uploading = false;
  final voting = <int>{};
  String? loadError;
  Widget face(int? id, String name) {
    final path = photos[id];
    return CircleAvatar(
      radius: 19,
      backgroundColor: context.club.accentSoft,
      foregroundColor: context.club.background,
      foregroundImage: path == null
          ? null
          : NetworkImage(ApiConfig.baseUrl + path),
      child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase()),
    );
  }

  Future<void> upload() async {
    if (uploading) return;
    setState(() => uploading = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (file == null) return;
      final res = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/me/avatar'),
            headers: {
              'Content-Type': 'application/json',
              'X-Photo-Token': AuthState.photoToken,
            },
            body: jsonEncode({'data': base64Encode(await file.readAsBytes())}),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) throw Exception();
      if (mounted) {
        setState(() => photos[AuthState.id!] = jsonDecode(res.body)['avatar']);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Не удалось загрузить фото. Проверь файл или войди заново.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  Future<void> vote(Map<String, dynamic> post, int i) async {
    final id = post['id'] as int;
    if (voting.contains(id)) return;
    setState(() => voting.add(id));
    try {
      final res = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/news/$id/vote'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'user_id': AuthState.id, 'option_index': i}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) throw Exception();
      if (mounted) setState(() => post['choice'] = i);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось сохранить голос')),
        );
      }
    } finally {
      if (mounted) setState(() => voting.remove(id));
    }
  }

  Widget poll(Map<String, dynamic> p) {
    final options = (p['poll_options'] ?? '').toString().split('|');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(
          p['poll_question'],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        for (final e in options.asMap().entries)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Material(
              color: e.key == p['choice']
                  ? context.club.accentSoft
                  : context.club.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                selected: e.key == p['choice'],
                selectedColor: context.club.background,
                leading: Icon(
                  e.key == p['choice']
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                ),
                title: Text(e.value),
                onTap: () => vote(p, e.key),
              ),
            ),
          ),
        if (voting.contains(p['id'])) const LinearProgressIndicator(),
      ],
    );
  }

  Widget _summary(
    IconData icon,
    String title,
    String? detail, {
    Widget? trailing,
    bool warm = false,
  }) {
    final color = warm ? context.club.accent : context.club.accentSoft;
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 21),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.4,
                  color: context.club.text,
                ),
              ),
              if (detail != null) ...[
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: TextStyle(fontSize: 13, color: context.club.textMuted),
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }

  String nextShiftLabel() {
    final shift = _nextShift;
    if (shift == null) return 'Смен пока нет';
    final date = DateTime.tryParse(shift['date'].toString());
    final time = (shift['time'] ?? '').toString().replaceAllMapped(
      RegExp(r'(\d\d:\d\d):\d\d'),
      (m) => m[1]!,
    );
    final today = DateUtils.dateOnly(DateTime.now());
    final day = date == null
        ? shift['date'].toString()
        : DateUtils.isSameDay(date, today)
        ? 'Сегодня'
        : DateUtils.isSameDay(date, DateUtils.addDaysToDate(today, 1))
        ? 'Завтра'
        : '${date.day.toString().padLeft(2, "0")}.${date.month.toString().padLeft(2, "0")}.${date.year}';
    return time.isEmpty ? day : '$day  ·  $time';
  }

  Widget teamCard() => _Card(
    child: Column(
      children: [
        InkWell(
          onTap: widget.onCalendar,
          borderRadius: BorderRadius.circular(16),
          child: _summary(
            LucideIcons.calendar_days,
            'Ближайшая смена',
            nextShiftLabel(),
            warm: true,
            trailing: widget.onCalendar == null
                ? null
                : Icon(
                    LucideIcons.chevron_right,
                    size: 18,
                    color: context.club.textHint,
                  ),
          ),
        ),
        const Divider(height: 32, indent: 55),
        _summary(
          LucideIcons.users_round,
          'Сегодня в смене',
          _today.isEmpty ? 'На сегодня смены не назначены' : null,
          trailing: _today.isEmpty
              ? null
              : Text(
                  _today.length.toString(),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: context.club.accentSoft,
                  ),
                ),
        ),
        for (final item in _today.take(allTeam ? _today.length : 3))
          Padding(
            padding: const EdgeInsets.only(top: 15),
            child: Row(
              children: [
                face(item['user_id'], item['name'] ?? ''),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['user_id'] == AuthState.id
                            ? 'Вы'
                            : item['name'] ?? 'Коллега',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        item['role'] ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.club.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: context.club.background,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    (item['time'] ?? '').toString().replaceAllMapped(
                      RegExp(r'(\d\d:\d\d):\d\d'),
                      (m) => m[1]!,
                    ),
                    style: TextStyle(fontSize: 12, color: context.club.success),
                  ),
                ),
              ],
            ),
          ),
        if (_today.length > 3)
          TextButton(
            onPressed: () => setState(() => allTeam = !allTeam),
            child: Text(allTeam ? 'Свернуть' : 'Вся смена'),
          ),
      ],
    ),
  );
  Widget learningCard(double progress) => _Card(
    child: Column(
      children: [
        _summary(
          LucideIcons.graduation_cap,
          'Обучение',
          null,
          trailing: Text(
            '$_coursesDone / $_coursesTotal',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.club.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: progress),
          duration: motion(context, 600),
          curve: Curves.easeOutQuart,
          builder: (context, value, _) => LinearProgressIndicator(
            value: value,
            minHeight: 5,
            borderRadius: BorderRadius.circular(12),
            color: context.club.accent,
            backgroundColor: context.club.progressBg,
          ),
        ),
        const SizedBox(height: 18),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Актуальные тесты',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        if (tests.isEmpty) Text(loadError ?? 'Нет назначенных тестов'),
        for (final t in tests.take(allTests ? tests.length : 3))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              t['title'],
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              t['passed'] ? 'Пройден' : 'Не пройден',
              style: TextStyle(fontSize: 12, color: context.club.textMuted),
            ),
            leading: Icon(
              t['passed']
                  ? Icons.check_circle_rounded
                  : Icons.play_circle_outline_rounded,
              color: t['passed']
                  ? context.club.success
                  : context.club.accentSoft,
            ),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      TestPlayScreen(testId: t['id'], title: t['title']),
                ),
              );
              if (mounted) await _load();
            },
          ),
        if (tests.length > 3)
          TextButton(
            onPressed: () => setState(() => allTests = !allTests),
            child: Text(allTests ? 'Свернуть' : 'Все тесты (${tests.length})'),
          ),
      ],
    ),
  );

  Future<void> _load() async {
    final userId = AuthState.id;
    if (userId == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      final responses = await Future.wait(
        [
          '/shifts',
          '/me/tests?user_id=$userId',
          '/employees',
          '/news?user_id=$userId',
          '/notifications?user_id=$userId',
        ].map((path) async {
          try {
            return await http
                .get(Uri.parse('${ApiConfig.baseUrl}$path'))
                .timeout(const Duration(seconds: 12));
          } catch (_) {
            return http.Response('', 503);
          }
        }),
      );
      final [shiftsRes, coursesRes, peopleRes, newsRes, notifRes] = responses;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final todayKey =
          '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      final avatars = <int, String>{};
      final barById = <int, String>{};
      if (peopleRes.statusCode == 200) {
        final body = jsonDecode(peopleRes.body) as Map<String, dynamic>;
        for (final row in (body['employees'] ?? []) as List<dynamic>) {
          final item = row as Map<String, dynamic>;
          final id = item['id'];
          if (id is int && item['avatar'] != null) avatars[id] = item['avatar'];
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

      final assigned = coursesRes.statusCode == 200
          ? (jsonDecode(coursesRes.body)['tests'] as List)
                .cast<Map<String, dynamic>>()
          : <Map<String, dynamic>>[];
      final sections = <int, bool>{};
      for (final t in assigned) {
        sections[t['section_id']] =
            (sections[t['section_id']] ?? true) && t['passed'] == true;
      }
      final coursesDone = sections.values.where((v) => v).length;
      final coursesTotal = sections.length;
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
        photos = avatars;
        tests = assigned;
        loadError = coursesRes.statusCode == 200 ? null : 'Тесты недоступны';
        _today = todayList;
        _coursesDone = coursesDone;
        _coursesTotal = coursesTotal;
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
    final progress = _coursesTotal == 0 ? 0.0 : _coursesDone / _coursesTotal;

    return Scaffold(
      backgroundColor: context.club.background,
      body: _loading
          ? Center(child: CircularProgressIndicator(color: context.club.accent))
          : DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(.65, -.86),
                  radius: 1.2,
                  colors: [
                    context.club.dark
                        ? const Color(0xff473858)
                        : const Color(0xffebdefd),
                    context.club.background,
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Загрузить фото',
                            onPressed: uploading ? null : upload,
                            icon: uploading
                                ? const CircularProgressIndicator()
                                : Badge(
                                    label: Icon(
                                      Icons.add,
                                      size: 12,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onPrimary,
                                    ),
                                    backgroundColor: context.club.accent,
                                    child: face(AuthState.id, name),
                                  ),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'КОНТАКТ БАР',
                              style: TextStyle(
                                letterSpacing: 1.6,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const ThemeModeButton(),
                          IconButton.filledTonal(
                            tooltip: 'Уведомления',
                            style: IconButton.styleFrom(
                              backgroundColor: context.club.surface,
                              foregroundColor: context.club.text,
                              elevation: 0,
                              side: BorderSide(
                                color: context.club.line.withValues(alpha: .48),
                              ),
                            ),
                            icon: Badge(
                              isLabelVisible: _unread > 0,
                              backgroundColor: context.club.accent,
                              child: const Icon(LucideIcons.bell, size: 22),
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
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          18,
                          8,
                          18,
                          28 + MediaQuery.paddingOf(context).bottom,
                        ),
                        children: [
                          ClubBanner(
                            'Привет, $name!',
                            '$role · $bar',
                            openKnowledge: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const KnowledgeSpace(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Rise(ms: 380, child: teamCard()),
                          const SizedBox(height: 12),
                          Rise(ms: 460, child: learningCard(progress)),
                          const SizedBox(height: 24),
                          // === Новости ===
                          const Text(
                            'Новости',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (_posts.isEmpty)
                            _Card(
                              child: Text(
                                'Пока нет новостей',
                                style: TextStyle(color: context.club.textMuted),
                              ),
                            )
                          else
                            ..._posts.take(5).map((p) {
                              final imageUrl = (p['image_url'] ?? '')
                                  .toString();
                              final fullImage = imageUrl.isEmpty
                                  ? ''
                                  : (imageUrl.startsWith('http')
                                        ? imageUrl
                                        : '${ApiConfig.baseUrl}$imageUrl');
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _Card(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (fullImage.isNotEmpty)
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          child: Image.network(
                                            fullImage,
                                            height: 180,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) =>
                                                const SizedBox.shrink(),
                                          ),
                                        ),
                                      if (fullImage.isNotEmpty)
                                        const SizedBox(height: 10),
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
                                      if ((p['poll_question'] ?? '')
                                          .toString()
                                          .isNotEmpty)
                                        poll(p),
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ],
                ),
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
      decoration: glass(context),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

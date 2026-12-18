import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/api/auth_state.dart';
import 'package:flutter_application_1/theme/app_colors.dart';

class ScheduleGridScreen extends StatefulWidget {
  const ScheduleGridScreen({super.key});

  @override
  State<ScheduleGridScreen> createState() => _ScheduleGridScreenState();
}

class _ScheduleGridScreenState extends State<ScheduleGridScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _period;

  List<Map<String, dynamic>> _employees = [];
  List<Map<String, dynamic>> _wishes = [];
  List<Map<String, dynamic>> _drafts = [];
  List<Map<String, dynamic>> _published = [];

  final ScrollController _namesVerticalController = ScrollController();
  final ScrollController _bodyVerticalController = ScrollController();
  final ScrollController _headerController = ScrollController();
  final ScrollController _bodyHorizontalController = ScrollController();

  DateTime? _visibleMonth;
  bool _forceClean = false;

  static const _weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
  static const _months = [
    '', 'январь', 'февраль', 'март', 'апрель', 'май', 'июнь',
    'июль', 'август', 'сентябрь', 'октябрь', 'ноябрь', 'декабрь',
  ];
  static const _nameColumnWidth = 168.0;
  static const _dayColumnWidth = 96.0;
  static const _targetBartenders = 2;
  static const _targetWaiters = 3;

  @override
  void initState() {
    super.initState();
    _bodyHorizontalController.addListener(_onHorizontalScroll);
    _bodyVerticalController.addListener(_syncNames);
    _namesVerticalController.addListener(_syncBodyFromNames);
    _load();
  }

  @override
  void dispose() {
    _namesVerticalController.dispose();
    _bodyVerticalController.dispose();
    _headerController.dispose();
    _bodyHorizontalController.dispose();
    super.dispose();
  }

  void _onHorizontalScroll() {
    _syncHeader();
    _updateVisibleMonth();
  }

  void _syncHeader() {
    if (_headerController.hasClients &&
        _headerController.offset != _bodyHorizontalController.offset) {
      _headerController.jumpTo(_bodyHorizontalController.offset);
    }
  }

  void _updateVisibleMonth() {
    final days = _daysOrEmpty();
    if (days.isEmpty || !_bodyHorizontalController.hasClients) return;
    final idx = (_bodyHorizontalController.offset / _dayColumnWidth).floor()
        .clamp(0, days.length - 1);
    final day = days[idx];
    final month = DateTime(day.year, day.month);
    if (_visibleMonth == null ||
        _visibleMonth!.year != month.year ||
        _visibleMonth!.month != month.month) {
      setState(() => _visibleMonth = month);
    }
  }

  bool _syncing = false;

  void _syncNames() {
    if (_syncing) return;
    if (_namesVerticalController.hasClients &&
        _namesVerticalController.offset != _bodyVerticalController.offset) {
      _syncing = true;
      _namesVerticalController.jumpTo(_bodyVerticalController.offset);
      _syncing = false;
    }
  }

  void _syncBodyFromNames() {
    if (_syncing) return;
    if (_bodyVerticalController.hasClients &&
        _bodyVerticalController.offset != _namesVerticalController.offset) {
      _syncing = true;
      _bodyVerticalController.jumpTo(_namesVerticalController.offset);
      _syncing = false;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final periodRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/periods/current'));
      final periodBody = jsonDecode(periodRes.body) as Map<String, dynamic>;
      final period = periodBody['period'] as Map<String, dynamic>?;

      if (period == null) {
        setState(() {
          _period = null;
          _loading = false;
        });
        return;
      }

      final id = period['id'];

      final empRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/employees'));
      final empBody = jsonDecode(empRes.body) as Map<String, dynamic>;
      final allEmps = (empBody['employees'] ?? []) as List;
      final myBar = AuthState.bar;

      final filteredEmps = allEmps
          .cast<Map<String, dynamic>>()
          .where((e) => myBar.isEmpty || (e['bar'] ?? '').toString() == myBar)
          .toList();

      filteredEmps.sort((a, b) =>
          (a['username'] ?? '').toString().compareTo((b['username'] ?? '').toString()));

      final wishesRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/wishes?period_id=$id'));
      final draftsRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/draft-shifts?period_id=$id'));
      final shiftsRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/shifts'));

      final start = DateTime.parse(period['start_date'].toString());
      final end = DateTime.parse(period['end_date'].toString());
      final published = ((jsonDecode(shiftsRes.body)['shifts'] ?? []) as List)
          .cast<Map<String, dynamic>>()
          .where((s) {
            final d = DateTime.tryParse((s['date'] ?? '').toString());
            if (d == null) return false;
            final day = DateTime(d.year, d.month, d.day);
            return !day.isBefore(DateTime(start.year, start.month, start.day)) &&
                !day.isAfter(DateTime(end.year, end.month, end.day));
          })
          .toList();

      setState(() {
        _period = period;
        _employees = filteredEmps;
        _wishes = ((jsonDecode(wishesRes.body)['wishes'] ?? []) as List).cast<Map<String, dynamic>>();
        _drafts = ((jsonDecode(draftsRes.body)['draft_shifts'] ?? []) as List).cast<Map<String, dynamic>>();
        _published = published;
        _loading = false;
        final days = _daysOrEmpty();
        if (days.isNotEmpty && _visibleMonth == null) {
          _visibleMonth = DateTime(days.first.year, days.first.month);
        }
      });
    } catch (e) {
      setState(() {
        _error = 'Не удалось загрузить данные';
        _loading = false;
      });
    }
  }

  List<DateTime> _daysOrEmpty() {
    if (_period == null) return [];
    return _days();
  }

  List<DateTime> _days() {
    final start = DateTime.parse(_period!['start_date'].toString());
    final end = DateTime.parse(_period!['end_date'].toString());
    return [
      for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1)))
        DateTime(d.year, d.month, d.day),
    ];
  }

  List<DateTime> _monthsInPeriod() {
    final days = _daysOrEmpty();
    final seen = <String>{};
    final out = <DateTime>[];
    for (final d in days) {
      final key = '${d.year}-${d.month}';
      if (seen.add(key)) out.add(DateTime(d.year, d.month));
    }
    return out;
  }

  String _monthLabel(DateTime m) => '${_months[m.month]} ${m.year}';

  void _jumpToMonth(DateTime month) {
    final days = _daysOrEmpty();
    final idx = days.indexWhere((d) => d.year == month.year && d.month == month.month);
    if (idx < 0) return;
    final offset = idx * _dayColumnWidth;
    if (_bodyHorizontalController.hasClients) {
      _bodyHorizontalController.animateTo(
        offset,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
    setState(() => _visibleMonth = month);
  }

  String _dateKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  bool _isWeekend(DateTime day) => day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;

  bool _isToday(DateTime day) {
    final now = DateTime.now();
    return day.year == now.year && day.month == now.month && day.day == now.day;
  }

  Map<String, dynamic>? _wishFor(int userId, String date) {
    for (final wish in _wishes) {
      if (wish['user_id'] == userId && wish['wish_date'].toString() == date) {
        return wish;
      }
    }
    return null;
  }

  Map<String, dynamic>? _draftFor(int userId, String date) {
    for (final draft in _drafts) {
      if (draft['user_id'] == userId && draft['shift_date'].toString() == date) {
        return draft;
      }
    }
    return null;
  }

  /// What employees would see after the next publish.
  String _normTime(String raw) {
    return raw
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll(' ', '')
        .toLowerCase();
  }

  String _normRole(String raw) => raw.trim().toLowerCase();

  String _shiftSig(dynamic userId, String date, String time, String role) {
    final id = int.tryParse(userId.toString()) ?? userId;
    final day = date.length >= 10 ? date.substring(0, 10) : date;
    return '$id|$day|${_normTime(time)}|${_normRole(role)}';
  }

  Set<String> _intendedShifts() {
    final set = <String>{};
    for (final emp in _employees) {
      final userId = emp['id'] as int;
      final role = (emp['employee_role'] ?? 'Официант').toString();
      for (final day in _daysOrEmpty()) {
        final date = _dateKey(day);
        final draft = _draftFor(userId, date);
        final wish = _wishFor(userId, date);
        if (draft != null) {
          set.add(_shiftSig(userId, date, (draft['time'] ?? '').toString(), (draft['role'] ?? '').toString()));
        } else if (wish != null && wish['wish_type'] != 'off') {
          final st = wish['start_time']?.toString() ?? '';
          final et = wish['end_time']?.toString() ?? '';
          if (st.isNotEmpty && et.isNotEmpty && st != 'null' && et != 'null') {
            set.add(_shiftSig(userId, date, '$st-$et', role));
          }
        }
      }
    }
    return set;
  }

  Set<String> _publishedSet() {
    final ids = _employees.map((e) => e['id']).toSet();
    final set = <String>{};
    for (final s in _published) {
      final userId = s['user_id'];
      final asInt = userId is int ? userId : int.tryParse('$userId');
      if (asInt == null || !ids.contains(asInt)) continue;
      final date = (s['date'] ?? '').toString();
      set.add(_shiftSig(userId, date, (s['time'] ?? '').toString(), (s['role'] ?? '').toString()));
    }
    return set;
  }

  bool get _hasChanges {
    if (_forceClean) return false;
    final a = _intendedShifts();
    final b = _publishedSet();
    if (a.length != b.length) return true;
    return !a.containsAll(b);
  }

  Future<void> _editCell(
    int userId,
    String username,
    String date,
    Map<String, dynamic>? existingDraft,
    Map<String, dynamic>? wish,
  ) async {
    if (wish?['wish_type'] == 'off' && existingDraft == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сотрудник отметил выходной — смену поставить нельзя')),
      );
      return;
    }

    TimeOfDay startTime = const TimeOfDay(hour: 10, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 18, minute: 0);
    String role = 'Официант';

    if (existingDraft != null) {
      final timeStr = (existingDraft['time'] ?? '').toString();
      final parts = timeStr.split(RegExp(r'\s*[–-]\s*'));
      if (parts.length >= 2) {
        startTime = _parseTime(parts[0].trim()) ?? startTime;
        endTime = _parseTime(parts[1].trim()) ?? endTime;
      }
      final r = (existingDraft['role'] ?? '').toString();
      if (r.isNotEmpty) role = r;
    } else if (wish != null) {
      startTime = _parseTime(wish['start_time']?.toString() ?? '') ?? startTime;
      endTime = _parseTime(wish['end_time']?.toString() ?? '') ?? endTime;
    }

    final result = await showDialog<_EditResult>(
      context: context,
      builder: (context) => _ShiftEditDialog(
        username: username,
        date: date,
        initialStart: startTime,
        initialEnd: endTime,
        initialRole: role,
        hasExisting: existingDraft != null,
        wishType: wish?['wish_type']?.toString(),
      ),
    );

    if (result == null) return;

    if (result.delete && existingDraft != null) {
      final id = existingDraft['id'];
      final response = await http.delete(Uri.parse('${ApiConfig.baseUrl}/draft-shifts/$id'));
      if (response.statusCode == 200) {
        await _load();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось удалить смену')),
        );
      }
      return;
    }

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/draft-shifts'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'period_id': _period!['id'],
        'user_id': userId,
        'shift_date': date,
        'start_time': _formatTime(result.start),
        'end_time': _formatTime(result.end),
        'role': result.role,
      }),
    );

    if (response.statusCode == 200) {
      _forceClean = false;
      await _load();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить смену')),
      );
    }
  }

  TimeOfDay? _parseTime(String s) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(s);
    if (m == null) return null;
    final h = int.tryParse(m.group(1)!);
    final min = int.tryParse(m.group(2)!);
    if (h == null || min == null) return null;
    return TimeOfDay(hour: h, minute: min);
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Сборка графика'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _load, child: const Text('Повторить')),
                    ],
                  ),
                )
              : _period == null
                  ? const Center(child: Text('Нет периода'))
                  : Column(
                      children: [
                        _buildHeader(),
                        _buildLegend(),
                        const Divider(height: 1),
                        Expanded(child: _buildGrid()),
                      ],
                    ),
    );
  }

  Widget _buildHeader() {
    final theme = Theme.of(context);
    final months = _monthsInPeriod();
    final current = _visibleMonth ?? (months.isNotEmpty ? months.first : null);
    final dirty = _hasChanges;
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Row(
        children: [
          if (current != null && months.isNotEmpty) _monthSwitcher(theme, months, current),
          const Spacer(),
          _statusPill(dirty, isDark),
          if (dirty) ...[
            const SizedBox(width: 8),
            _updateButton(),
          ],
        ],
      ),
    );
  }

  Widget _monthSwitcher(ThemeData theme, List<DateTime> months, DateTime current) {
    final idx = months.indexWhere((m) => m.year == current.year && m.month == current.month);
    final i = idx < 0 ? 0 : idx;
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _navIcon(
            Icons.chevron_left,
            i > 0 ? () => _jumpToMonth(months[i - 1]) : null,
          ),
          PopupMenuButton<DateTime>(
            tooltip: 'Месяц',
            offset: const Offset(0, 36),
            onSelected: _jumpToMonth,
            itemBuilder: (ctx) => months
                .map((m) => PopupMenuItem(
                      value: m,
                      child: Text(_monthLabel(m)),
                    ))
                .toList(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                _monthLabel(current),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          _navIcon(
            Icons.chevron_right,
            i < months.length - 1 ? () => _jumpToMonth(months[i + 1]) : null,
          ),
        ],
      ),
    );
  }

  Widget _navIcon(IconData icon, VoidCallback? onTap) {
    return SizedBox(
      width: 28,
      height: 36,
      child: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 18,
        onPressed: onTap,
        icon: Icon(icon),
      ),
    );
  }

  Widget _statusPill(bool dirty, bool isDark) {
    final color = dirty ? AppColors.warning : AppColors.success;
    final bg = dirty
        ? (isDark ? const Color(0xFF5D422F) : const Color(0xFFFFF4E5))
        : (isDark ? const Color(0xFF244942) : const Color(0xFFE8F5E9));
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(dirty ? Icons.circle : Icons.check_circle, size: 10, color: color),
          const SizedBox(width: 6),
          Text(
            dirty ? 'Есть изменения' : 'Актуально',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }

  Widget _updateButton() {
    final published = _period!['status'] == 'published';
    return FilledButton.tonalIcon(
      style: FilledButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: const Size(0, 32),
      ),
      icon: Icon(published ? Icons.refresh : Icons.publish, size: 16),
      label: Text(published ? 'Обновить' : 'Опубликовать', style: const TextStyle(fontSize: 12)),
      onPressed: _publish,
    );
  }

  Future<void> _publish() async {
    final published = _period!['status'] == 'published';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(published ? 'Обновить смены?' : 'Опубликовать график?'),
        content: const Text(
          'Черновики и принятые пожелания станут сменами. '
          'Сотрудники увидят их после обновления календаря.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Да')),
        ],
      ),
    );
    if (confirmed != true) return;

    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/periods/${_period!['id']}/publish'),
    );
    if (res.statusCode == 200) {
      _forceClean = true;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('График обновлён у сотрудников')),
        );
      }
      await _load();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось опубликовать')),
      );
    }
  }

  Widget _buildLegend() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          _legendItem(isDark ? const Color(0xFF244942) : const Color(0xFFE8F5E9), 'Смена стоит'),
          _legendItem(isDark ? const Color(0xFF5D422F) : const Color(0xFFFFF3E0), 'Пожелание (с временем)'),
          _legendItem(isDark ? const Color(0xFF59364F) : const Color(0xFFF5E8E6), 'Выходной'),
          _legendItem(isDark ? const Color(0xFF3D3652) : const Color(0xFFF2EBFA), 'Пусто'),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color)),
      ],
    );
  }

  Widget _buildGrid() {
    final days = _daysOrEmpty();
    if (days.isEmpty || _employees.isEmpty) {
      return const Center(child: Text('Нет данных для отображения'));
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _nameColumnWidth,
          child: Column(
            children: [
              _buildNameHeader(),
              Expanded(
                child: SingleChildScrollView(
                  controller: _namesVerticalController,
                  child: Column(children: _employees.map(_buildNameCell).toList()),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Column(
            children: [
              SingleChildScrollView(
                controller: _headerController,
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                child: _buildDaysHeader(days),
              ),
              Expanded(
                child: Scrollbar(
                  controller: _bodyHorizontalController,
                  thumbVisibility: true,
                  trackVisibility: true,
                  child: SingleChildScrollView(
                    controller: _bodyHorizontalController,
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      controller: _bodyVerticalController,
                      child: _buildDaysBody(days),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNameHeader() {
    final theme = Theme.of(context);
    return Container(
      height: 72,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: const Text('Сотрудник', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }

  Widget _buildNameCell(Map<String, dynamic> emp) {
    final name = (emp['username'] ?? '').toString();
    final role = (emp['employee_role'] ?? '').toString();
    final theme = Theme.of(context);
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.dividerColor, width: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          if (role.isNotEmpty)
            Text(role, style: TextStyle(fontSize: 11, color: theme.textTheme.bodySmall?.color),
                maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }


  List<int> _coverageFor(DateTime day) {
    final date = _dateKey(day);
    var bar = 0;
    var wait = 0;
    for (final emp in _employees) {
      final userId = emp['id'] as int;
      final draft = _draftFor(userId, date);
      final wish = _wishFor(userId, date);
      String? role;
      if (draft != null) {
        role = (draft['role'] ?? emp['employee_role'] ?? '').toString();
      } else if (wish != null && wish['wish_type'] != 'off') {
        final st = wish['start_time']?.toString() ?? '';
        final et = wish['end_time']?.toString() ?? '';
        if (st.isNotEmpty && et.isNotEmpty && st != 'null' && et != 'null') {
          role = (emp['employee_role'] ?? '').toString();
        }
      }
      if (role == null || role.isEmpty) continue;
      if (role.contains('Бар')) {
        bar++;
      } else if (role.contains('Офиц')) {
        wait++;
      }
    }
    return [bar, wait];
  }

  Widget _buildDaysHeader(List<DateTime> days) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Row(
      children: days.map((day) {
        final weekend = _isWeekend(day);
        final today = _isToday(day);
        final cov = _coverageFor(day);
        final bar = cov[0];
        final wait = cov[1];
        final short = bar < _targetBartenders || wait < _targetWaiters;
        return Container(
          width: _dayColumnWidth,
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: short
                ? (isDark ? const Color(0xFF59364F) : const Color(0xFFF8E8E6))
                : today
                    ? AppColors.accent.withValues(alpha: isDark ? 0.22 : 0.14)
                    : weekend
                        ? (isDark ? const Color(0xFF3D3652) : const Color(0xFFF2EBFA))
                        : theme.colorScheme.surface,
            border: Border(
              bottom: BorderSide(color: short ? AppColors.error : (today ? AppColors.accent : theme.dividerColor)),
              right: BorderSide(color: theme.dividerColor, width: 0.5),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('${day.day}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: today ? AppColors.accent : null,
                  )),
              Text(_weekdays[day.weekday - 1],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: weekend ? AppColors.accent : theme.textTheme.bodySmall?.color,
                  )),
              const SizedBox(height: 2),
              Text(
                'Б $bar/$_targetBartenders · О $wait/$_targetWaiters',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: short ? AppColors.error : AppColors.success,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDaysBody(List<DateTime> days) {
    return Column(
      children: _employees.map((emp) {
        final userId = emp['id'] as int;
        final name = (emp['username'] ?? '').toString();
        return Row(
          children: days.map((day) {
            final date = _dateKey(day);
            return _buildCell(
              day: day,
              userId: userId,
              name: name,
              date: date,
              wish: _wishFor(userId, date),
              draft: _draftFor(userId, date),
            );
          }).toList(),
        );
      }).toList(),
    );
  }

  Widget _buildCell({
    required DateTime day,
    required int userId,
    required String name,
    required String date,
    required Map<String, dynamic>? wish,
    required Map<String, dynamic>? draft,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final weekend = _isWeekend(day);
    final isOff = wish?['wish_type'] == 'off';
    final isWish = wish != null && !isOff && draft == null;

    Color bg = Colors.transparent;
    if (draft != null) {
      bg = isDark ? const Color(0xFF244942) : const Color(0xFFE8F5E9);
    } else if (isWish) {
      bg = isDark ? const Color(0xFF5D422F) : const Color(0xFFFFF3E0);
    } else if (isOff) {
      bg = isDark ? const Color(0xFF59364F) : const Color(0xFFF5E8E6);
    } else if (weekend) {
      bg = isDark ? const Color(0xFF302B40) : const Color(0xFFFBF7FF);
    }

    Widget content;
    if (draft != null) {
      final time = (draft['time'] ?? '').toString();
      final role = (draft['role'] ?? '').toString();
      final shortRole = role == 'Официант' ? 'Оф' : role == 'Бармен' ? 'Бар' : role;
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(time.replaceAll(' ', ''),
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, height: 1.1),
              textAlign: TextAlign.center),
          if (shortRole.isNotEmpty)
            Text(shortRole, style: const TextStyle(fontSize: 10, color: AppColors.success, fontWeight: FontWeight.w600)),
        ],
      );
    } else if (isOff) {
      content = const Icon(Icons.block, size: 16, color: AppColors.error);
    } else if (isWish) {
      final st = wish['start_time']?.toString();
      final et = wish['end_time']?.toString();
      final hasTime = st != null && et != null && st.isNotEmpty && et.isNotEmpty && st != 'null';
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (hasTime)
            Text('$st\n$et',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, height: 1.1, color: AppColors.warning),
                textAlign: TextAlign.center)
          else
            Text(wish['wish_type'] == 'can' ? 'Могу' : 'Хочу',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.warning)),
        ],
      );
    } else {
      content = Text('·', style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 16));
    }

    return InkWell(
      onTap: () => _editCell(userId, name, date, draft, wish),
      child: Container(
        width: _dayColumnWidth,
        height: 64,
        decoration: BoxDecoration(
          color: bg,
          border: Border(
            right: BorderSide(color: theme.dividerColor, width: 0.5),
            bottom: BorderSide(color: theme.dividerColor, width: 0.5),
          ),
        ),
        alignment: Alignment.center,
        child: content,
      ),
    );
  }
}

class _EditResult {
  final TimeOfDay start;
  final TimeOfDay end;
  final String role;
  final bool delete;

  _EditResult({required this.start, required this.end, required this.role, this.delete = false});
}

class _ShiftEditDialog extends StatefulWidget {
  final String username;
  final String date;
  final TimeOfDay initialStart;
  final TimeOfDay initialEnd;
  final String initialRole;
  final bool hasExisting;
  final String? wishType;

  const _ShiftEditDialog({
    required this.username,
    required this.date,
    required this.initialStart,
    required this.initialEnd,
    required this.initialRole,
    required this.hasExisting,
    this.wishType,
  });

  @override
  State<_ShiftEditDialog> createState() => _ShiftEditDialogState();
}

class _ShiftEditDialogState extends State<_ShiftEditDialog> {
  late TimeOfDay _start;
  late TimeOfDay _end;
  late String _role;

  @override
  void initState() {
    super.initState();
    _start = widget.initialStart;
    _end = widget.initialEnd;
    _role = widget.initialRole;
  }

  Future<void> _pick(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => isStart ? _start = picked : _end = picked);
    }
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.username, style: const TextStyle(fontSize: 18)),
          Text(widget.date, style: TextStyle(fontSize: 14, color: Theme.of(context).textTheme.bodySmall?.color, fontWeight: FontWeight.normal)),
          if (widget.wishType == 'want' || widget.wishType == 'can')
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                widget.wishType == 'can' ? 'Могу выйти' : 'Хочет выйти',
                style: const TextStyle(fontSize: 12, color: AppColors.warning),
              ),
            ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 8,
            children: [
              ActionChip(label: const Text('День 12–22'), onPressed: () => setState(() { _start = const TimeOfDay(hour: 12, minute: 0); _end = const TimeOfDay(hour: 22, minute: 0); })),
              ActionChip(label: const Text('Вечер 18–02'), onPressed: () => setState(() { _start = const TimeOfDay(hour: 18, minute: 0); _end = const TimeOfDay(hour: 2, minute: 0); })),
              ActionChip(label: const Text('Утро 10–18'), onPressed: () => setState(() { _start = const TimeOfDay(hour: 10, minute: 0); _end = const TimeOfDay(hour: 18, minute: 0); })),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: () => _pick(true), child: Text('Начало  ${_fmt(_start)}'))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(onPressed: () => _pick(false), child: Text('Конец  ${_fmt(_end)}'))),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _role,
            decoration: const InputDecoration(labelText: 'Роль', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'Официант', child: Text('Официант')),
              DropdownMenuItem(value: 'Бармен', child: Text('Бармен')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _role = v);
            },
          ),
        ],
      ),
      actions: [
        if (widget.hasExisting)
          TextButton(
            onPressed: () => Navigator.pop(context, _EditResult(start: _start, end: _end, role: _role, delete: true)),
            child: const Text('Удалить', style: TextStyle(color: AppColors.error)),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _EditResult(start: _start, end: _end, role: _role)),
          child: const Text('Поставить'),
        ),
      ],
    );
  }
}

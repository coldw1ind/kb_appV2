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

  final ScrollController _namesVerticalController = ScrollController();
  final ScrollController _bodyVerticalController = ScrollController();
  final ScrollController _headerController = ScrollController();
  final ScrollController _bodyHorizontalController = ScrollController();

  static const _weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
  static const _nameColumnWidth = 168.0;
  static const _dayColumnWidth = 92.0;

  @override
  void initState() {
    super.initState();
    _bodyHorizontalController.addListener(_syncHeader);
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

  void _syncHeader() {
    if (_headerController.hasClients && _headerController.offset != _bodyHorizontalController.offset) {
      _headerController.jumpTo(_bodyHorizontalController.offset);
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

      // Sort by username for stable order
      filteredEmps.sort((a, b) =>
          (a['username'] ?? '').toString().compareTo((b['username'] ?? '').toString()));

      final wishesRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/wishes?period_id=$id'));
      final draftsRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/draft-shifts?period_id=$id'));

      setState(() {
        _period = period;
        _employees = filteredEmps;
        _wishes = ((jsonDecode(wishesRes.body)['wishes'] ?? []) as List).cast<Map<String, dynamic>>();
        _drafts = ((jsonDecode(draftsRes.body)['draft_shifts'] ?? []) as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Не удалось загрузить данные';
        _loading = false;
      });
    }
  }

  List<DateTime> _days() {
    final start = DateTime.parse(_period!['start_date'].toString());
    final end = DateTime.parse(_period!['end_date'].toString());
    return [
      for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1)))
        DateTime(d.year, d.month, d.day),
    ];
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

  Future<void> _editCell(int userId, String username, String date, Map<String, dynamic>? existingDraft) async {
    final wish = _wishFor(userId, date);
    if (wish?['wish_type'] == 'off') {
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
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/draft-shifts/$id'),
      );
      if (response.statusCode == 200) {
        await _load();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Не удалось удалить смену')),
          );
        }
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Сборка графика'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.text,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: AppColors.error)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _load, child: const Text('Повторить')),
                    ],
                  ),
                )
              : _period == null
                  ? const Center(child: Text('Нет открытого периода'))
                  : Column(
                      children: [
                        _buildHeader(),
                        _buildLegend(),
                        const Divider(height: 1),
                        Expanded(child: _buildGrid()),
                        _buildBottomButtons(),
                      ],
                    ),
    );
  }

  Widget _buildHeader() {
    final days = _days();
    final start = days.isNotEmpty ? days.first : null;
    final end = days.isNotEmpty ? days.last : null;
    String range = '';
    if (start != null && end != null) {
      range = '${start.day}.${start.month.toString().padLeft(2, '0')} — ${end.day}.${end.month.toString().padLeft(2, '0')}';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _period!['title'].toString(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                if (range.isNotEmpty)
                  Text(
                    range,
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.teal.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _statusLabel(_period!['status'].toString()),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.teal,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _statusLabel(String status) {
    if (status == 'published') return 'Опубликован';
    if (status == 'collecting') return 'Сбор пожеланий';
    return 'Черновик';
  }

  Widget _buildLegend() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          _legendItem(const Color(0xFFE8F5E9), 'Смена стоит'),
          _legendItem(const Color(0xFFFFF3E0), 'Хочет выйти'),
          _legendItem(const Color(0xFFF5E8E6), 'Выходной'),
          _legendItem(const Color(0xFFF0EDE9), 'Пусто'),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.accent, width: 2),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              const Text('Сегодня', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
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
            border: Border.all(color: AppColors.line),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _buildGrid() {
    final days = _days();
    if (days.isEmpty || _employees.isEmpty) {
      return const Center(child: Text('Нет данных для отображения'));
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Fixed names column
        SizedBox(
          width: _nameColumnWidth,
          child: Column(
            children: [
              _buildNameHeader(),
              Expanded(
                child: SingleChildScrollView(
                  controller: _namesVerticalController,
                  child: Column(
                    children: _employees.map((emp) => _buildNameCell(emp)).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Scrollable days
        Expanded(
          child: Column(
            children: [
              // Header row (synced horizontally)
              SingleChildScrollView(
                controller: _headerController,
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                child: _buildDaysHeader(days),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _bodyHorizontalController,
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    controller: _bodyVerticalController,
                    child: _buildDaysBody(days),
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
    return Container(
      height: 56,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: Color(0xFFF5F0EB),
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: const Text(
        'Сотрудник',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }

  Widget _buildNameCell(Map<String, dynamic> emp) {
    final name = (emp['username'] ?? '').toString();
    final role = (emp['employee_role'] ?? emp['role'] ?? '').toString();
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line, width: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          if (role.isNotEmpty)
            Text(
              role,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }

  Widget _buildDaysHeader(List<DateTime> days) {
    return Row(
      children: days.map((day) {
        final weekend = _isWeekend(day);
        final today = _isToday(day);
        return Container(
          width: _dayColumnWidth,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: today
                ? AppColors.accent.withValues(alpha: 0.12)
                : weekend
                    ? const Color(0xFFF8F4F0)
                    : const Color(0xFFF5F0EB),
            border: Border(
              bottom: BorderSide(color: today ? AppColors.accent : AppColors.line),
              right: const BorderSide(color: AppColors.line, width: 0.5),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: today ? AppColors.accent : AppColors.text,
                ),
              ),
              Text(
                _weekdays[day.weekday - 1],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: weekend ? AppColors.accent : AppColors.textMuted,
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
            final wish = _wishFor(userId, date);
            final draft = _draftFor(userId, date);
            return _buildCell(
              day: day,
              userId: userId,
              name: name,
              date: date,
              wish: wish,
              draft: draft,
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
    final weekend = _isWeekend(day);
    final isOff = wish?['wish_type'] == 'off';
    final isWant = wish?['wish_type'] == 'want';

    Color bg = Colors.transparent;
    if (draft != null) {
      bg = const Color(0xFFE8F5E9);
    } else if (isWant) {
      bg = const Color(0xFFFFF3E0);
    } else if (isOff) {
      bg = const Color(0xFFF5E8E6);
    } else if (weekend) {
      bg = const Color(0xFFFAF7F5);
    }

    Widget content;
    if (draft != null) {
      final time = (draft['time'] ?? '').toString();
      final role = (draft['role'] ?? '').toString();
      final shortRole = role == 'Официант' ? 'Оф' : role == 'Бармен' ? 'Бар' : role;
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            time.replaceAll(' ', ''),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, height: 1.1),
            textAlign: TextAlign.center,
          ),
          if (shortRole.isNotEmpty)
            Text(
              shortRole,
              style: const TextStyle(fontSize: 10, color: AppColors.success, fontWeight: FontWeight.w600),
            ),
        ],
      );
    } else if (isOff) {
      content = const Icon(Icons.block, size: 16, color: AppColors.error);
    } else if (isWant) {
      content = const Icon(Icons.check_circle_outline, size: 18, color: AppColors.warning);
    } else {
      content = const Text('·', style: TextStyle(color: AppColors.textHint, fontSize: 16));
    }

    return InkWell(
      onTap: () => _editCell(userId, name, date, draft),
      child: Container(
        width: _dayColumnWidth,
        height: 64,
        decoration: BoxDecoration(
          color: bg,
          border: Border(
            right: const BorderSide(color: AppColors.line, width: 0.5),
            bottom: const BorderSide(color: AppColors.line, width: 0.5),
          ),
        ),
        alignment: Alignment.center,
        child: content,
      ),
    );
  }

  Widget _buildBottomButtons() {
    final status = _period!['status'].toString();
    final published = status == 'published';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          icon: Icon(published ? Icons.refresh : Icons.publish),
          label: Text(published
              ? 'Обновить график у сотрудников'
              : 'Опубликовать график'),
          onPressed: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(published ? 'Обновить смены?' : 'Опубликовать график?'),
                content: const Text(
                  'Текущие черновики станут сменами. '
                  'Сотрудники увидят их в своём календаре после обновления.',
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
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dialog
// ---------------------------------------------------------------------------

class _EditResult {
  final TimeOfDay start;
  final TimeOfDay end;
  final String role;
  final bool delete;

  _EditResult({
    required this.start,
    required this.end,
    required this.role,
    this.delete = false,
  });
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
      setState(() {
        if (isStart) {
          _start = picked;
        } else {
          _end = picked;
        }
      });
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
          Text(widget.date, style: const TextStyle(fontSize: 14, color: AppColors.textMuted, fontWeight: FontWeight.normal)),
          if (widget.wishType == 'want')
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Хочет выйти', style: TextStyle(fontSize: 12, color: AppColors.warning)),
            ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pick(true),
                  child: Text('Начало  ${_fmt(_start)}'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pick(false),
                  child: Text('Конец  ${_fmt(_end)}'),
                ),
              ),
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
            onPressed: () => Navigator.pop(
              context,
              _EditResult(start: _start, end: _end, role: _role, delete: true),
            ),
            child: const Text('Удалить', style: TextStyle(color: AppColors.error)),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(
            context,
            _EditResult(start: _start, end: _end, role: _role),
          ),
          child: const Text('Поставить'),
        ),
      ],
    );
  }
}

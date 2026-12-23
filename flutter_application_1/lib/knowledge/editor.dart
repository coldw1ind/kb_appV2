part of 'workspace.dart';

Widget sheet(
  BuildContext c,
  String title,
  Widget body, {
  Widget? bottom,
  List<Widget> actions = const [],
}) => Scaffold(
  backgroundColor: c.kb.surface,
  appBar: AppBar(
    automaticallyImplyLeading: false,
    leading: c.kb.iconAction(LucideIcons.x, 'Закрыть', () => Navigator.pop(c)),
    title: Text(title),
    actions: [...actions, gap(8)],
    bottom: const PreferredSize(
      preferredSize: Size.fromHeight(1),
      child: Divider(),
    ),
  ),
  body: Column(
    children: [
      Expanded(child: body),
      if (bottom != null) ...[
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: bottom,
        ),
      ],
    ],
  ),
);

Future<int?> choose(
  BuildContext context,
  String title,
  List<RowData> rows, {
  int? selected,
  bool all = false,
}) {
  String q = '';
  return panel<int>(
    context,
    StatefulBuilder(
      builder: (c, update) {
        final values = rows
            .where(
              (r) => [
                r['title'],
                r['username'],
                r['email'],
                r['employee_role'],
                r['phone'],
              ].join(' ').toLowerCase().contains(q),
            )
            .toList();
        return sheet(
          c,
          title,
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  autofocus: true,
                  onChanged: (s) => update(() => q = s.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'Поиск',
                    prefixIcon: Icon(LucideIcons.search),
                  ),
                ),
              ),
              if (all)
                ListTile(
                  leading: const Icon(LucideIcons.list),
                  title: Text(title),
                  onTap: () => Navigator.pop(c, 0),
                ),
              Expanded(
                child: values.isEmpty
                    ? context.kb.emptyView(
                        description: q.isEmpty
                            ? 'В этом разделе пока нет записей.'
                            : 'Измените поисковый запрос.',
                      )
                    : ListView.builder(
                        itemCount: values.length,
                        itemBuilder: (_, i) {
                          final r = values[i];
                          return ListTile(
                            leading: context.kb.symbol(r['kind'] ?? 'people'),
                            title: Text(r['title'] ?? r['username']),
                            subtitle: context.kb.caption(
                              r['employee_role'] ??
                                  r['email'] ??
                                  labels[r['kind']] ??
                                  '',
                            ),
                            trailing: selected == r['id']
                                ? Icon(
                                    LucideIcons.check,
                                    color: context.kb.violet,
                                  )
                                : null,
                            onTap: () => Navigator.pop(c, r['id']),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class Editor extends StatefulWidget {
  const Editor({
    super.key,
    required this.db,
    required this.kind,
    this.row,
    this.initial,
  });
  final KnowledgeStore db;
  final String kind;
  final RowData? row, initial;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  KnowledgeStore get db => widget.db;
  String get k => widget.kind;
  late final RowData data = {
    'kind': k,
    'owner_id': k == 'message' ? null : db.me,
    'status': 'planned',
    ...?widget.initial,
  };
  bool saving = false;
  String? error;
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(
    text: widget.row?['title'] ?? widget.initial?['title'] ?? '',
  );
  @override
  void initState() {
    super.initState();
    final r = widget.row;
    if (r != null) {
      for (final field in [
        'title',
        'body',
        'owner_id',
        'revision',
        'status',
        'due_on',
        'minutes',
        'url',
        'email',
        'phone',
        'amount',
        ...linkFields,
      ]) {
        data[field] = r[field];
      }
    }
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    if (data['owner_id'] == null) {
      setState(() => error = 'Выберите получателя');
      return;
    }
    form.currentState!.save();
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final edit = widget.row != null;
      await db.change(
        edit ? 'entries/${widget.row!['id']}' : 'entries',
        data: data,
        method: edit ? 'PUT' : 'POST',
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = '$e';
        });
      }
    }
  }

  Future<void> pickFile() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'docx',
          'xlsx',
          'pptx',
          'png',
          'jpg',
          'jpeg',
          'txt',
        ],
        withData: true,
      );
      if (res == null || !mounted) return;
      final f = res.files.single;
      if (f.bytes == null || f.size == 0 || f.size > 8 * 1024 * 1024) {
        setState(() => error = 'Выберите непустой файл до 8 МБ');
        return;
      }
      setState(() {
        error = null;
        data['file_name'] = f.name;
        data['file_data'] = base64Encode(f.bytes!);
        if (title.text.isEmpty) title.text = f.name;
      });
    } catch (e) {
      if (mounted) setState(() => error = 'Не удалось открыть файл');
    }
  }

  Widget field(
    String key,
    String label, {
    bool required = false,
    int lines = 1,
    int max = 180,
    TextInputType? keyboard,
  }) {
    final numeric = key == 'amount' || key == 'minutes';
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: key == 'title' ? title : null,
        initialValue: key == 'title' ? null : data[key]?.toString(),
        minLines: lines,
        maxLines: lines == 1 ? 1 : null,
        keyboardType: keyboard,
        maxLength: max,
        style: context.kb.style(15, weight: FontWeight.w500),
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: true,
          counterText: '',
          suffixText: key == 'amount' ? '₽' : null,
        ),
        validator: (raw) {
          final s = raw?.trim() ?? '';
          if (required && s.isEmpty) return 'Заполните поле';
          if (s.isEmpty) return null;
          if (key == 'minutes' &&
              ((int.tryParse(s) ?? 0) < 1 || int.parse(s) > 1440)) {
            return 'От 1 до 1440 минут';
          }
          if (key == 'amount' &&
              !RegExp(r'^\d{1,12}([,.]\d{1,2})?$').hasMatch(s)) {
            return 'Проверьте сумму';
          }
          if (key == 'email' &&
              !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s)) {
            return 'Проверьте почту';
          }
          return null;
        },
        onSaved: (v) {
          final s = v?.trim() ?? '';
          data[key] = numeric
              ? num.tryParse(s.replaceAll(',', '.'))
              : s.isEmpty && key != 'body'
              ? null
              : s;
        },
      ),
    );
  }

  Widget select(
    String key,
    String label,
    List<RowData> opts, {
    bool required = false,
  }) {
    final val = data[key];
    final name = key == 'owner_id'
        ? (db.staff[val]?['username'])
        : (db.byId[val]?['title']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: touch(
        InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            contentPadding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
          ),
          child: Row(
            children: [
              Expanded(
                child: context.kb.caption(
                  name ?? 'Выбрать',
                  color: name == null ? context.kb.muted : context.kb.ink,
                  size: 14,
                ),
              ),
              if (val != null && !required)
                GestureDetector(
                  onTap: () => setState(() => data[key] = null),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Icon(LucideIcons.x, size: 17),
                  ),
                ),
              const Icon(LucideIcons.chevron_down, size: 16),
              gap(6),
            ],
          ),
        ),
        () async {
          final id = await choose(context, label, opts, selected: val);
          if (mounted && id != null) setState(() => data[key] = id);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final work = k == 'activity' || k == 'task';
    final message = k == 'message';
    return sheet(
      context,
      widget.row == null ? labels[k]! : 'Изменить запись',
      Form(
        key: form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(21),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (message)
                select(
                  'owner_id',
                  'Получатель',
                  db.people.where((p) => p['id'] != db.me).toList(),
                  required: true,
                ),
              if (k == 'document')
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: OutlinedButton.icon(
                    onPressed: pickFile,
                    icon: const Icon(LucideIcons.paperclip),
                    label: Text(
                      data['file_name'] ??
                          widget.row?['file_name'] ??
                          'Прикрепить файл до 8 МБ',
                    ),
                  ),
                ),
              field('title', switch (k) {
                'contact' => 'Имя или организация',
                'message' => 'Тема',
                'time' => 'Что сделано',
                _ => 'Название',
              }, required: true),
              if (k == 'contact') ...[
                field(
                  'email',
                  'Электронная почта',
                  keyboard: TextInputType.emailAddress,
                ),
                field(
                  'phone',
                  'Телефон',
                  keyboard: TextInputType.phone,
                  max: 60,
                ),
              ],
              if (k == 'deal')
                field(
                  'amount',
                  'Сумма сделки',
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              if (k == 'site' || k == 'document')
                field(
                  'url',
                  'Ссылка',
                  keyboard: TextInputType.url,
                  max: 2000,
                  required: k == 'site',
                ),
              if (k == 'time')
                field(
                  'minutes',
                  'Минуты',
                  required: true,
                  keyboard: TextInputType.number,
                ),
              field(
                'body',
                message
                    ? 'Сообщение'
                    : materials.contains(k)
                    ? 'Содержание'
                    : 'Описание',
                lines: materials.contains(k) ? 6 : 3,
                max: 100000,
                required: message || ['article', 'guide', 'policy'].contains(k),
              ),
              if (!message)
                select('owner_id', 'Ответственный', db.people, required: true),
              if (tracked.contains(k)) ...[
                DropdownButtonFormField<String>(
                  initialValue: data['status'],
                  decoration: const InputDecoration(labelText: 'Статус'),
                  items: [
                    for (final s in stages.entries)
                      DropdownMenuItem(value: s.key, child: Text(s.value)),
                  ],
                  onChanged: (s) => setState(() => data['status'] = s),
                ),
                gap(16),
                touch(
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'Срок'),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            data['due_on'] == null
                                ? 'Без срока'
                                : dateLabel(data['due_on']),
                          ),
                        ),
                        if (data['due_on'] != null)
                          GestureDetector(
                            onTap: () => setState(() => data['due_on'] = null),
                            child: const Icon(LucideIcons.x),
                          ),
                        gap(12),
                        const Icon(LucideIcons.calendar_days),
                      ],
                    ),
                  ),
                  () async {
                    final day = await showDatePicker(
                      context: context,
                      initialDate:
                          DateTime.tryParse(data['due_on'] ?? '') ??
                          DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2150),
                    );
                    if (mounted && day != null) {
                      setState(() => data['due_on'] = dayKey(day));
                    }
                  },
                ),
                gap(18),
              ],
              if (!message && k != 'project')
                select('project_id', 'Проект', db.kind('project')),
              if (work || k == 'deal')
                select(
                  'material_id',
                  'Материал базы знаний',
                  db.live.where((r) => materials.contains(r['kind'])).toList(),
                ),
              if (work || k == 'deal')
                select('contact_id', 'Контакт', db.kind('contact')),
              if (work) select('deal_id', 'Сделка', db.kind('deal')),
            ],
          ),
        ),
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                error!,
                style: context.kb.style(13, color: context.kb.error),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(context),
                child: const Text('Отмена'),
              ),
              gap(10),
              FilledButton(
                onPressed: saving ? null : save,
                child: Text(
                  saving
                      ? 'Сохранение…'
                      : message
                      ? 'Отправить'
                      : widget.row == null
                      ? 'Создать'
                      : 'Сохранить',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

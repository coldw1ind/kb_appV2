part of 'workspace.dart';

Future<void> archiveEntry(
  BuildContext c,
  KnowledgeStore db,
  RowData row,
) async {
  final text = row['archived'] ? 'Восстановить' : 'В архив';
  final ok = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(text),
      content: Text(row['title']),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(text),
        ),
      ],
    ),
  );
  if (ok == true) {
    try {
      await db.change(
        "entries/${row['id']}/archive?revision=${row['revision']}",
      );
    } catch (e) {
      if (c.mounted) notice(c, '$e');
    }
  }
}

class Reader extends StatefulWidget {
  final KnowledgeStore db;
  final int id;
  final bool manage;
  const Reader({
    super.key,
    required this.db,
    required this.id,
    required this.manage,
  });
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  final text = TextEditingController();
  final scroll = ScrollController();
  final tags = <int>{};
  final focus = FocusNode();
  bool sending = false;
  KnowledgeStore get db => widget.db;
  RowData get r => db.byId[widget.id]!;
  @override
  void dispose() {
    text.dispose();
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> post() async {
    final body = text.text.trim();
    if (body.isEmpty || sending) return;
    final mentions = {
      for (final p in db.people)
        if (RegExp(
              '@${RegExp.escape(p["username"])}'
              r'(?![a-zA-Zа-яА-ЯёЁ0-9_])',
            ).hasMatch(body) &&
            (tags.contains(p['id']) ||
                db.people.where((v) => v['username'] == p['username']).length ==
                    1))
          p['id'],
    };
    try {
      setState(() => sending = true);
      await db.change(
        'entries/${widget.id}/comments',
        data: {'body': body, 'mentions': mentions.toList()},
      );
      if (!mounted) return;
      text.clear();
      tags.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
      });
    } catch (e) {
      if (mounted) notice(context, '$e');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> tag() async {
    final options = db.people
        .where(
          (p) =>
              materials.contains(r['kind']) ||
              r['kind'] == 'project' ||
              managerRoles.contains(p['employee_role']) ||
              p['id'] == r['owner_id'],
        )
        .toList();
    final id = await choose(context, 'Упомянуть сотрудника', options);
    if (id == null || !mounted) return;
    tags.add(id);
    final i = text.selection.isValid ? text.selection.start : text.text.length;
    final value = '${i == 0 ? "" : " "}@${db.name(id)} ';
    text.value = TextEditingValue(
      text: text.text.replaceRange(i, i, value),
      selection: TextSelection.collapsed(offset: i + value.length),
    );
    focus.requestFocus();
  }

  Future<void> linked(int id) async {
    await panel(context, Reader(db: db, id: id, manage: widget.manage));
  }

  Widget link(RowData other) => ListTile(
    leading: context.kb.symbol(other['kind'], size: 32),
    contentPadding: EdgeInsets.zero,
    title: context.kb.caption(
      other['title'],
      color: context.kb.ink,
      size: 14,
      lines: 2,
    ),
    subtitle: context.kb.caption(labels[other['kind']]!),
    trailing: const Icon(LucideIcons.chevron_right, size: 17),
    onTap: () => linked(other['id']),
  );
  Future<void> download() async {
    try {
      final bytes = await db.file(widget.id);
      await FilePicker.platform.saveFile(
        fileName: r['file_name'],
        bytes: bytes,
      );
    } catch (e) {
      if (mounted) notice(context, 'Не удалось сохранить файл');
    }
  }

  Future<void> setStage(String value) async {
    try {
      await db.change(
        'entries/${widget.id}/status',
        method: 'PATCH',
        data: {'status': value, 'revision': r['revision']},
      );
    } catch (e) {
      if (mounted) notice(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: db,
    builder: (context, _) {
      if (!db.byId.containsKey(widget.id)) {
        return sheet(context, 'Запись', context.kb.emptyView());
      }
      final kind = r['kind'];
      final archived = r['archived'] == true;
      final message = kind == 'message';
      final canEdit = widget.manage && db.admin && !message;
      final notes = db.comments.where((n) => n['entry_id'] == widget.id);
      final related = {
        for (final f in linkFields)
          if (db.byId[r[f]] != null) r[f] as int,
        for (final other in db.live)
          if (linkFields.any((f) => other[f] == widget.id)) other['id'] as int,
      };
      final peer = r['created_by'] == db.me ? r['owner_id'] : r['created_by'];
      return sheet(
        context,
        labels[kind]!,
        ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(23, 22, 23, 36),
          children: [
            if (archived) const Text('В архиве'),
            SelectableText(
              r['title'],
              style: context.kb.style(
                24,
                spacing: -.6,
                weight: FontWeight.w800,
              ),
            ),
            gap(16),
            Row(
              children: [
                context.kb.person(db, message ? peer : r['owner_id'], size: 36),
                gap(10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      context.kb.caption(
                        db.name(message ? peer : r['owner_id']),
                        color: context.kb.ink,
                        weight: FontWeight.w700,
                        size: 14,
                      ),
                      context.kb.caption(
                        '${message ? (peer == r["owner_id"] ? "Получатель" : "Отправитель") : "Ответственный"} · ${dateLabel(r['created_at'], clock: true)}',
                        size: 12,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            gap(18),
            if (tracked.contains(kind))
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (!archived &&
                      (canEdit ||
                          (['activity', 'task'].contains(kind) &&
                              r['owner_id'] == db.me)))
                    PopupMenuButton<String>(
                      tooltip: 'Сменить статус',
                      onSelected: setStage,
                      itemBuilder: (_) => [
                        for (final t in stages.entries)
                          PopupMenuItem(value: t.key, child: Text(t.value)),
                      ],
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          context.kb.stage(r),
                          gap(4),
                          const Icon(LucideIcons.chevron_down, size: 15),
                        ],
                      ),
                    )
                  else
                    context.kb.stage(r),
                  if (r['due_on'] != null)
                    context.kb.caption('До ${dateLabel(r['due_on'])}'),
                  if (r['amount'] != null)
                    Text(
                      "${r['amount']} ₽",
                      style: context.kb.style(18, weight: FontWeight.w800),
                    ),
                ],
              ),
            if (r['email'] != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LucideIcons.mail),
                title: SelectableText(r['email']),
                trailing: context.kb.iconAction(
                  LucideIcons.send,
                  'Написать',
                  () =>
                      openUrl(context, Uri(scheme: 'mailto', path: r['email'])),
                ),
              ),
            if (r['phone'] != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LucideIcons.phone),
                title: SelectableText(r['phone']),
              ),
            if (r['minutes'] != null) Text("${r['minutes']} мин"),
            if ((r['body'] ?? '').isNotEmpty) ...[
              gap(14),
              SelectableText(
                r['body'],
                style: context.kb
                    .style(15, weight: FontWeight.w500)
                    .copyWith(height: 1.7),
              ),
            ],
            if (r['file_name'] != null) ...[
              gap(12),
              OutlinedButton.icon(
                onPressed: download,
                icon: const Icon(LucideIcons.download),
                label: Text(r['file_name']),
              ),
            ],
            if (r['url'] != null)
              TextButton.icon(
                onPressed: () => openUrl(context, Uri.parse(r['url'])),
                icon: const Icon(LucideIcons.external_link),
                label: Text(r['url']),
              ),
            if (related.isNotEmpty) ...[
              gap(16),
              const Divider(),
              gap(15),
              Text(
                'Связанные записи',
                style: context.kb.style(16, weight: FontWeight.w800),
              ),
              for (final id in related) link(db.byId[id]!),
            ],
            if (canEdit && !archived && materials.contains(kind)) ...[
              gap(16),
              OutlinedButton.icon(
                icon: const Icon(LucideIcons.plus, size: 17),
                onPressed: () async {
                  final done = await panel<bool>(
                    context,
                    Editor(
                      db: db,
                      kind: 'activity',
                      initial: {
                        'material_id': widget.id,
                        'project_id': r['project_id'],
                      },
                    ),
                  );
                  if (done == true && context.mounted) {
                    notice(context, 'Дело создано');
                  }
                },
                label: const Text('Создать связанное дело'),
              ),
            ],
            if (!message) ...[
              gap(22),
              const Divider(),
              gap(20),
              Text(
                'Комментарии · ${notes.length}',
                style: context.kb.style(17, weight: FontWeight.w800),
              ),
              gap(14),
              for (final n in notes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      context.kb.person(db, n['author_id']),
                      gap(10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            context.kb.caption(
                              db.name(n['author_id']),
                              color: context.kb.ink,
                              weight: FontWeight.w800,
                            ),
                            context.kb.caption(
                              dateLabel(n['created_at'], clock: true),
                              size: 11,
                            ),
                            gap(5),
                            SelectableText(
                              n['body'],
                              style: context.kb
                                  .style(14, weight: FontWeight.w500)
                                  .copyWith(height: 1.48),
                            ),
                            if ((n['mentions'] as List).isNotEmpty) ...[
                              gap(6),
                              Wrap(
                                spacing: 5,
                                children: [
                                  for (final uid in n['mentions'])
                                    context.kb.pill(
                                      '@${db.name(uid)}',
                                      context.kb.violet,
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
        actions: canEdit
            ? [
                if (!archived)
                  context.kb.iconAction(
                    LucideIcons.pencil,
                    'Изменить',
                    () => panel(context, Editor(db: db, kind: kind, row: r)),
                  ),
                context.kb.iconAction(
                  archived ? LucideIcons.rotate_ccw : LucideIcons.archive,
                  archived ? 'Восстановить' : 'В архив',
                  () => archiveEntry(context, db, r),
                ),
              ]
            : [],
        bottom: archived
            ? null
            : message
            ? FilledButton.icon(
                onPressed: () => panel(
                  context,
                  Editor(
                    db: db,
                    kind: 'message',
                    initial: {'owner_id': peer, 'title': r['title']},
                  ),
                ),
                icon: const Icon(LucideIcons.reply),
                label: const Text('Ответить'),
              )
            : Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: text,
                      focusNode: focus,
                      maxLines: 4,
                      minLines: 1,
                      enabled: !sending,
                      decoration: InputDecoration(
                        hintText: 'Комментарий',
                        prefixIcon: context.kb.iconAction(
                          LucideIcons.at_sign,
                          'Упомянуть',
                          tag,
                        ),
                      ),
                    ),
                  ),
                  gap(8),
                  IconButton.filled(
                    onPressed: sending ? null : post,
                    tooltip: 'Отправить',
                    icon: Icon(
                      LucideIcons.send,
                      size: 19,
                      color: context.kb.onAccent,
                    ),
                  ),
                ],
              ),
      );
    },
  );
}

Future<void> openUrl(BuildContext c, Uri uri) async {
  try {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception();
    }
  } catch (_) {
    if (c.mounted) notice(c, 'Не удалось открыть ссылку');
  }
}

class Finder extends StatefulWidget {
  final KnowledgeStore db;
  const Finder({super.key, required this.db});
  @override
  State<Finder> createState() => _FinderState();
}

class _FinderState extends State<Finder> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final results = widget.db.matches(q);
    return sheet(
      context,
      'Поиск',
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: true,
              onChanged: (s) => setState(() => q = s),
              onSubmitted: (_) {
                if (results.isNotEmpty) {
                  Navigator.pop(context, results.first['id']);
                }
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(LucideIcons.search),
                hintText: widget.db.admin
                    ? 'Статьи, сделки, контакты…'
                    : 'Поиск по материалам и задачам',
              ),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? context.kb.emptyView(description: 'Нет совпадений')
                : ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (context, i) {
                      final r = results[i];
                      return ListTile(
                        leading: context.kb.symbol(r['kind']),
                        title: Text(r['title']),
                        subtitle: Text(
                          '${labels[r['kind']]} · ${widget.db.name(r['owner_id'])}',
                        ),
                        onTap: () => Navigator.pop(context, r['id']),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class Inbox extends StatelessWidget {
  const Inbox({super.key, required this.db});
  final KnowledgeStore db;
  static const text = {
    'message': 'Новое сообщение',
    'assigned': 'Вы назначены ответственным',
    'mention': 'Вас упомянули',
    'status': 'Статус изменён',
    'comment': 'Новый комментарий',
  };
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: db,
    builder: (context, _) => sheet(
      context,
      'Уведомления',
      db.alerts.isEmpty
          ? context.kb.emptyView(title: 'Новых уведомлений нет')
          : ListView(
              children: [
                for (final n in db.alerts)
                  ListTile(
                    leading: context.kb.person(db, n['actor_id']),
                    title: Text(db.byId[n['entry_id']]?['title'] ?? ''),
                    subtitle: Text(
                      '${text[n['kind']]} · ${db.name(n['actor_id'])}',
                    ),
                    trailing: n['seen']
                        ? null
                        : Icon(
                            Icons.circle,
                            color: context.kb.violet,
                            size: 10,
                          ),
                    onTap: () => Navigator.pop(context, n['entry_id']),
                  ),
              ],
            ),
      bottom: db.unread.isEmpty
          ? null
          : TextButton(
              onPressed: () async {
                try {
                  await db.mark();
                } catch (e) {
                  if (context.mounted) notice(context, '$e');
                }
              },
              child: const Text('Отметить все прочитанными'),
            ),
    ),
  );
}

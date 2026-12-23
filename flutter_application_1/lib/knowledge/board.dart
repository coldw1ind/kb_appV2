part of 'workspace.dart';

extension _Board on _KnowledgeState {
  List<RowData> rows() {
    final base = filter == 'archive'
        ? db.entries.where((r) => r['archived'] == true)
        : db.live;
    final values = base.where((r) {
      final kind = r['kind'];
      final assigned = !widget.desktop && view == 'task' && kind == 'activity';
      if (!assigned &&
          (view == 'material' ? !materials.contains(kind) : kind != view)) {
        return false;
      }
      if (owner != null && owner != r['owner_id']) return false;
      if (type != null && type != kind) return false;
      if (contact != null && contact != r['contact_id']) return false;
      if (stages.containsKey(filter) && r['status'] != filter) return false;
      if (filter == 'mine' && r['owner_id'] != db.me) return false;
      if (query.isEmpty) return true;
      final hay = [
        r['title'],
        r['body'],
        r['file_name'],
        r['phone'],
        r['email'],
        db.name(r['owner_id']),
        for (final key in linkFields) db.byId[r[key]]?['title'],
      ].whereType<String>().join(' ').toLowerCase();
      return hay.contains(query.toLowerCase());
    }).toList();
    return ascending ? values.reversed.toList() : values;
  }

  Widget board(bool narrow) {
    final data = rows();
    final canCreate = widget.desktop || view == 'message';
    return LayoutBuilder(
      builder: (c, b) {
        final small = narrow || b.maxHeight < 490;
        final side = small ? 14.0 : 30.0;
        final heading = widget.desktop ? (small ? 112.0 : 152.0) : 0.0;
        final pad = heading == 0 ? 14.0 : heading + 6;
        final perPage = compact ? 12 : 9;
        final pages = math.max(1, (data.length / perPage).ceil());
        final current = page.clamp(0, pages - 1);
        final shown = data.skip(current * perPage).take(perPage);
        return Stack(
          children: [
            if (widget.desktop)
              Container(
                height: heading + 75,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: context.kb.dark
                        ? const [
                            Color(0xff42395a),
                            Color(0xff39324c),
                            AppColors.background,
                          ]
                        : const [
                            Color(0xffeeecff),
                            Color(0xfff4f0fe),
                            Color(0xfff6f7fb),
                          ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(.64, -1.2),
                            radius: 1.55,
                            colors: [
                              context.kb.dark
                                  ? const Color(0x775f4055)
                                  : const Color(0xefffdfe9),
                              context.kb.dark
                                  ? const Color(0x005f4055)
                                  : const Color(0x00ffdee8),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (!small)
                      Positioned(
                        top: 0,
                        right: 0,
                        height: 146,
                        width: math.min(b.maxWidth * .53, 620),
                        child: const ClipRect(
                          child: CustomPaint(painter: BookArt()),
                        ),
                      ),
                  ],
                ),
              ),
            RefreshIndicator(
              onRefresh: db.refresh,
              child: ListView(
                key: ValueKey('$view$current'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(side, 0, side, 24),
                children: [
                  if (widget.desktop)
                    SizedBox(
                      height: pad,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  style: context.kb.style(
                                    small ? 23 : 32,
                                    weight: FontWeight.w800,
                                    spacing: -1,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              gap(small ? 12 : 22),
                              createButton(small),
                            ],
                          ),
                          if (section == 'kb') ...[
                            gap(small ? 10 : 21),
                            SizedBox(
                              height: 40,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  for (final t in tabs.entries)
                                    Padding(
                                      padding: EdgeInsets.only(
                                        right: small ? 5 : 8,
                                      ),
                                      child: touch(
                                        AnimatedContainer(
                                          duration: motion(context, 190),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 15,
                                          ),
                                          decoration: BoxDecoration(
                                            color: tab == t.key
                                                ? (context.kb.dark
                                                      ? const Color(0x1af9e6ff)
                                                      : const Color(0xbaffffff))
                                                : Colors.transparent,
                                            borderRadius: curve(24),
                                            border: Border.all(
                                              color: tab == t.key
                                                  ? (context.kb.dark
                                                        ? const Color(
                                                            0x32ffffff,
                                                          )
                                                        : Colors.white)
                                                  : Colors.transparent,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                icons[t.key],
                                                color: t.key == tab
                                                    ? context.kb.active
                                                    : context.kb.muted,
                                                size: 17,
                                              ),
                                              gap(7),
                                              context.kb.caption(
                                                t.value,
                                                color: t.key == tab
                                                    ? context.kb.active
                                                    : context.kb.dark
                                                    ? context.kb.muted
                                                    : const Color(0xff565a73),
                                                size: 14,
                                                weight: FontWeight.w700,
                                              ),
                                            ],
                                          ),
                                        ),
                                        () => go(t.key),
                                        radius: 24,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    gap(14),
                  Container(
                    decoration: small ? null : glass(context, radius: 24),
                    clipBehavior: small ? Clip.none : Clip.antiAlias,
                    child: Column(
                      children: [
                        controls(small, data.length),
                        if (!small) tableHeader(),
                        if (data.isEmpty)
                          SizedBox(
                            height: math.max(250, b.maxHeight - pad - 197),
                            child: context.kb.emptyView(
                              description: filtered
                                  ? 'Измените условия поиска или сбросьте фильтры'
                                  : canCreate
                                  ? emptyHint()
                                  : null,
                              action: filtered
                                  ? TextButton.icon(
                                      onPressed: () => change(clear),
                                      icon: const Icon(
                                        LucideIcons.rotate_ccw,
                                        size: 16,
                                      ),
                                      label: const Text('Сбросить фильтры'),
                                    )
                                  : null,
                            ),
                          )
                        else ...[
                          for (final row in shown)
                            small ? mobileRow(row) : tableRow(row),
                        ],
                        if (!small || pages > 1)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: small ? 2 : 23,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(color: context.kb.line),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: context.kb.caption(
                                    'Всего записей: ${data.length}',
                                    size: 12,
                                  ),
                                ),
                                if (pages > 1) ...[
                                  IconButton(
                                    onPressed: current > 0
                                        ? () => change(() => page = current - 1)
                                        : null,
                                    icon: const Icon(
                                      LucideIcons.chevron_left,
                                      size: 18,
                                    ),
                                  ),
                                  context.kb.caption(
                                    '${current + 1} из $pages',
                                  ),
                                  IconButton(
                                    onPressed: current < pages - 1
                                        ? () => change(() => page = current + 1)
                                        : null,
                                    icon: const Icon(
                                      LucideIcons.chevron_right,
                                      size: 18,
                                    ),
                                  ),
                                ] else
                                  const SizedBox(height: 24),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  bool get filtered =>
      filter != 'all' ||
      owner != null ||
      contact != null ||
      type != null ||
      query.isNotEmpty;
  String emptyHint() => switch (view) {
    'activity' => 'Создайте дело и привяжите к нему материал из базы знаний.',
    'material' => 'Добавьте первую статью, инструкцию или регламент.',
    'document' => 'Загрузите документ и укажите ответственного.',
    'message' => 'Напишите первому собеседнику.',
    _ => 'Добавьте первую запись с помощью кнопки «Создать».',
  };
  Widget createButton(bool small) {
    final choices = <String>{
      if (labels.containsKey(view)) view,
      if (view == 'material') ...materials,
      'activity',
      'task',
      'article',
      'guide',
      'policy',
      'document',
      'deal',
      'contact',
      'project',
      'time',
      'site',
      'message',
    };
    return PopupMenuButton<String>(
      tooltip: 'Создать запись',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      constraints: const BoxConstraints(maxHeight: 520, minWidth: 205),
      onSelected: (k) => create(
        k,
        initial: {
          if (contact != null && ['activity', 'deal', 'task'].contains(k))
            'contact_id': contact,
        },
      ),
      itemBuilder: (_) =>
          context.kb.menuItems({for (final k in choices) k: labels[k]!}),
      child: LiquidPill(
        tone: Gel.mint,
        child: Container(
          height: small ? 40 : 43,
          padding: EdgeInsets.symmetric(horizontal: small ? 12 : 18),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.plus, size: 18, color: Colors.white),
              gap(7),
              context.kb.caption(
                'Создать',
                size: 14,
                color: Colors.white,
                weight: FontWeight.w700,
              ),
              gap(10),
              const Icon(
                LucideIcons.chevron_down,
                size: 15,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget controls(bool small, int count) {
    final byContact =
        widget.desktop && ['activity', 'deal', 'task'].contains(view);
    final statuses = tracked.contains(view);
    final showTools = widget.desktop || view != 'message';
    final mainFilter = Row(
      children: [
        Expanded(
          child: Container(
            height: 44,
            decoration: context.kb.card(
              radius: 24,
              color: context.kb.surface.withValues(alpha: .7),
            ),
            child: Row(
              children: [
                if (byContact && !small) ...[
                  contactPicker(),
                  SizedBox(
                    height: 21,
                    child: VerticalDivider(width: 1, color: context.kb.line),
                  ),
                ],
                Expanded(
                  child: TextField(
                    controller: searchText,
                    onChanged: (s) => change(() {
                      query = s.trim();
                      page = 0;
                    }),
                    style: context.kb.style(13),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      fillColor: Colors.transparent,
                      hintText: 'Поиск',
                      hintStyle: context.kb.style(
                        13,
                        color: context.kb.muted,
                        weight: FontWeight.w500,
                      ),
                      prefixIcon: const Icon(LucideIcons.search, size: 17),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 38,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 13,
                        horizontal: 4,
                      ),
                      suffixIcon: query.isEmpty
                          ? null
                          : context.kb.iconAction(
                              LucideIcons.x,
                              'Очистить',
                              () => change(() {
                                searchText.clear();
                                query = '';
                                page = 0;
                              }),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (small && byContact) ...[gap(7), contactPicker(short: true)],
        if (small && showTools) ...[gap(7), filterButton(true)],
        if (small && !widget.desktop && view == 'message') ...[
          gap(7),
          context.kb.iconAction(
            LucideIcons.square_pen,
            'Написать',
            () => create('message'),
          ),
        ],
      ],
    );
    Widget chip(String key, String text) {
      final on = filter == key && (key != 'all' || type == null);
      return touch(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              context.kb.caption(
                text,
                size: 13,
                color: on ? context.kb.violet : context.kb.muted,
                weight: FontWeight.w700,
              ),
              if (on) ...[
                gap(7),
                context.kb.caption(
                  '$count',
                  color: context.kb.violet,
                  size: 12,
                  weight: FontWeight.w700,
                ),
              ],
            ],
          ),
        ),
        () => change(() {
          filter = key;
          if (key == "all") type = null;
          page = 0;
        }),
        color: on ? context.kb.lilac : null,
        radius: 22,
      );
    }

    final options = {
      'mine': 'Мои записи',
      if (statuses) ...{'active': 'В работе', 'done': 'Завершённые'},
      if (widget.desktop) 'archive': 'Архив',
    };
    final tools = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        chip('all', small ? 'Все' : departments[view] ?? 'Все'),
        gap(3),
        if (statuses) chip('planned', 'Планированные'),
        if (view == 'material' && small)
          PopupMenuButton<String>(
            tooltip: 'Тип материала',
            onSelected: (k) => change(() {
              type = k;
              page = 0;
            }),
            itemBuilder: (_) => context.kb.menuItems({
              for (final k in materials) k: labels[k]!,
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                children: [
                  context.kb.caption(
                    labels[type] ?? 'Тип материала',
                    color: type != null ? context.kb.violet : context.kb.muted,
                    weight: FontWeight.w700,
                  ),
                  gap(5),
                  const Icon(LucideIcons.chevron_down, size: 14),
                ],
              ),
            ),
          ),
        if (view == 'material' && !small)
          for (final k in ['article', 'guide', 'policy', 'document'])
            touch(
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                child: context.kb.caption(
                  labels[k]!,
                  color: type == k ? context.kb.violet : context.kb.muted,
                ),
              ),
              () => change(() {
                type = type == k ? null : k;
                page = 0;
              }),
              color: type == k ? context.kb.lilac : null,
            ),
        if (view != 'message')
          PopupMenuButton<String>(
            tooltip: 'Другие фильтры',
            onSelected: (k) => change(() {
              filter = k;
              page = 0;
            }),
            itemBuilder: (_) => [
              for (final item in options.entries)
                PopupMenuItem(value: item.key, child: Text(item.value)),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                children: [
                  context.kb.caption(
                    options[filter] ?? 'Ещё',
                    color: options.containsKey(filter)
                        ? context.kb.violet
                        : context.kb.muted,
                    weight: FontWeight.w700,
                  ),
                  gap(5),
                  const Icon(LucideIcons.chevron_down, size: 14),
                ],
              ),
            ),
          ),
      ],
    );
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: small ? 4 : 17,
        horizontal: small ? 0 : 20,
      ),
      child: LayoutBuilder(
        builder: (c, b) {
          final stack = small || b.maxWidth < 905 || view == 'material';
          final action = Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: tools,
                ),
              ),
              if (!small) filterButton(false),
            ],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (stack) ...[
                mainFilter,
                gap(8),
                action,
              ] else
                Row(
                  children: [
                    Expanded(flex: 4, child: mainFilter),
                    gap(24),
                    Expanded(flex: 5, child: action),
                  ],
                ),
              if (owner != null || contact != null || (!small && type != null))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      if (owner != null)
                        InputChip(
                          label: Text(db.name(owner)),
                          onDeleted: () => change(() => owner = null),
                        ),
                      if (contact != null)
                        InputChip(
                          label: Text(db.byId[contact]?['title'] ?? ''),
                          onDeleted: () => change(() => contact = null),
                        ),
                      if (type != null && !small)
                        InputChip(
                          label: Text(labels[type]!),
                          onDeleted: () => change(() => type = null),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget contactPicker({bool short = false}) => touch(
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          if (!short) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 145),
              child: context.kb.caption(
                db.byId[contact]?['title'] ?? 'Все контакты',
                color: context.kb.ink,
                weight: FontWeight.w600,
              ),
            ),
            gap(9),
            const Icon(LucideIcons.chevron_down, size: 15),
          ] else
            Icon(
              LucideIcons.contact,
              color: contact == null ? context.kb.muted : context.kb.violet,
            ),
        ],
      ),
    ),
    () async {
      final id = await choose(
        context,
        'Все контакты',
        db.kind('contact'),
        selected: contact,
        all: true,
      );
      if (id != null) {
        change(() {
          contact = id == 0 ? null : id;
          page = 0;
        });
      }
    },
    color: short ? context.kb.surface : null,
    tip: 'Фильтр по контакту',
  );
  Widget filterButton(bool small) => touch(
    LiquidPill(
      tone: Gel.clear,
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 12),

        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.sliders_horizontal,
              size: 16,
              color: filtered ? context.kb.violet : context.kb.ink,
            ),
            if (!small) ...[
              gap(8),
              context.kb.caption(
                'Фильтры',
                color: context.kb.ink,
                weight: FontWeight.w700,
              ),
            ],
          ],
        ),
      ),
    ),
    () async {
      final id = await choose(
        context,
        'Все ответственные',
        db.people,
        selected: owner,
        all: true,
      );
      if (id != null) {
        change(() {
          owner = id == 0 ? null : id;
          page = 0;
        });
      }
    },
    tip: 'Фильтр по сотруднику',
    radius: 22,
  );
  Widget tableHeader() => Container(
    height: 47,
    decoration: BoxDecoration(
      color: context.kb.frost.withValues(alpha: .68),
      border: Border.symmetric(
        horizontal: BorderSide(color: context.kb.line.withValues(alpha: .45)),
      ),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 23),
    child: Row(
      children: [
        Expanded(
          flex: 52,
          child: context.kb.caption(
            view == 'activity'
                ? 'Дела'
                : view == 'material'
                ? 'Материалы'
                : titleForColumn(),
            weight: FontWeight.w700,
          ),
        ),
        Expanded(
          flex: 25,
          child: context.kb.caption(
            view == 'message' ? 'Собеседник' : 'Ответственный',
            weight: FontWeight.w700,
          ),
        ),
        Expanded(
          flex: 23,
          child: touch(
            Row(
              children: [
                Flexible(
                  child: context.kb.caption(
                    'Дата создания',
                    weight: FontWeight.w700,
                  ),
                ),
                gap(5),
                Icon(
                  ascending ? LucideIcons.arrow_up : LucideIcons.arrow_down,
                  size: 14,
                ),
              ],
            ),
            () => change(() {
              ascending = !ascending;
              page = 0;
            }),
          ),
        ),
        const SizedBox(width: 38),
      ],
    ),
  );
  String titleForColumn() => switch (view) {
    'task' => 'Задачи',
    'deal' => 'Сделки',
    'contact' => 'Контакты',
    _ => title,
  };
  int who(RowData row) => row['kind'] == 'message' && row['created_by'] != db.me
      ? row['created_by']
      : row['owner_id'];
  Widget summary(RowData row) {
    final desc = <String>[
      if (view == 'material') labels[row['kind']]!,
      if (row['amount'] != null) '${row['amount']} ₽',
      if (row['minutes'] != null) '${row['minutes']} мин',
      if (row['email'] != null) row['email'],
      if (row['file_name'] != null) row['file_name'],
      if (row['due_on'] != null) 'До ${dateLabel(row['due_on'])}',
      for (final key in linkFields)
        if (db.byId[row[key]] != null) db.byId[row[key]]!['title'],
    ];
    final unread = db.unread.any((a) => a['entry_id'] == row['id']);
    return Row(
      children: [
        Badge(
          isLabelVisible: unread,
          child: context.kb.symbol(row['kind'], size: compact ? 32 : 39),
        ),
        gap(12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              context.kb.caption(
                row['title'],
                size: 14,
                color: context.kb.ink,
                weight: FontWeight.w700,
              ),
              if (!compact && desc.isNotEmpty) ...[
                gap(3),
                context.kb.caption(desc.join('  ·  '), size: 12),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget tableRow(RowData row) => Column(
    children: [
      touch(
        Container(
          padding: const EdgeInsets.fromLTRB(23, 0, 19, 0),
          height: compact ? 53 : 72,
          child: Row(
            children: [
              Expanded(
                flex: 52,
                child: Padding(
                  padding: const EdgeInsets.only(right: 22),
                  child: Row(
                    children: [
                      Expanded(child: summary(row)),
                      if (tracked.contains(view)) ...[
                        gap(7),
                        context.kb.stage(row),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 25,
                child: Row(
                  children: [
                    context.kb.person(db, who(row), size: 30),
                    gap(9),
                    Expanded(
                      child: context.kb.caption(
                        db.name(who(row)),
                        color: context.kb.ink,
                        weight: FontWeight.w600,
                      ),
                    ),
                    gap(9),
                  ],
                ),
              ),
              Expanded(
                flex: 23,
                child: context.kb.caption(
                  dateLabel(row['created_at']),
                  color: context.kb.muted,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Действия',
                icon: const Icon(LucideIcons.ellipsis),
                onSelected: (k) async {
                  if (k == 'open') {
                    showEntry(row['id']);
                  } else if (k == 'edit') {
                    await panel(
                      context,
                      Editor(db: db, kind: row['kind'], row: row),
                    );
                  } else {
                    await archiveEntry(context, db, row);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'open', child: Text('Открыть')),
                  if (view != 'message' && !row['archived'])
                    const PopupMenuItem(value: 'edit', child: Text('Изменить')),
                  if (view != 'message')
                    PopupMenuItem(
                      value: 'archive',
                      child: Text(row['archived'] ? 'Восстановить' : 'В архив'),
                    ),
                ],
              ),
            ],
          ),
        ),
        () => showEntry(row['id']),
        radius: 0,
      ),
      const Divider(),
    ],
  );

  Widget mobileRow(RowData row) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: touch(
      Container(
        padding: const EdgeInsets.all(14),
        decoration: glass(context, radius: 20),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: summary(row)),
                const Icon(LucideIcons.chevron_right, size: 17),
              ],
            ),
            gap(14),
            Row(
              children: [
                context.kb.person(db, who(row), size: 24),
                gap(7),
                Expanded(
                  child: context.kb.caption(db.name(who(row)), size: 12),
                ),
                gap(5),
                if (tracked.contains(view))
                  context.kb.stage(row)
                else
                  context.kb.caption(dateLabel(row['created_at']), size: 12),
              ],
            ),
          ],
        ),
      ),
      () => showEntry(row['id']),
      radius: 20,
    ),
  );
}

part of 'workspace.dart';

extension _ExtraTools on _KnowledgeState {
  Widget toolPage(Widget body, {Widget? action}) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: context.kb.style(
                26,
                weight: FontWeight.w800,
                spacing: -.7,
              ),
            ),
          ),
          ?action,
        ],
      ),
      gap(20),
      Container(
        decoration: context.kb.card(shadow: true),
        padding: const EdgeInsets.all(18),
        child: Material(type: MaterialType.transparency, child: body),
      ),
    ],
  );
  Widget calendar() {
    final first = DateTime(month.year, month.month);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final offset = first.weekday - 1;
    final due = db.live.where((r) => r['due_on'] == dayKey(picked));
    void move(int delta) => change(() {
      month = DateTime(month.year, month.month + delta);
      picked = month;
    });
    return toolPage(
      Column(
        children: [
          Row(
            children: [
              context.kb.iconAction(
                LucideIcons.chevron_left,
                'Назад',
                () => move(-1),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '${_longMonths[first.month - 1]} ${first.year}',
                    style: context.kb.style(17, weight: FontWeight.w800),
                  ),
                ),
              ),
              context.kb.iconAction(
                LucideIcons.chevron_right,
                'Вперёд',
                () => move(1),
              ),
            ],
          ),
          gap(16),
          Row(
            children: [
              for (final s in ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'])
                Expanded(child: Center(child: context.kb.caption(s))),
            ],
          ),
          gap(8),
          for (int w = 0; w < (days + offset) / 7; w++)
            Row(
              children: List.generate(7, (i) {
                final d = w * 7 + i - offset + 1;
                final date = DateTime(month.year, month.month, d);
                final selected = dayKey(picked) == dayKey(date);
                final count = db.live
                    .where((r) => r['due_on'] == dayKey(date))
                    .length;
                return Expanded(
                  child: d < 1 || d > days
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.all(2),
                          child: touch(
                            SizedBox(
                              height: 52,
                              child: Center(
                                child: Badge(
                                  isLabelVisible: count > 0,
                                  label: Text('$count'),
                                  backgroundColor: context.kb.green,
                                  textColor: context.kb.onAccent,
                                  child: Text(
                                    '$d',
                                    style: context.kb.style(
                                      14,
                                      color: selected
                                          ? context.kb.onAccent
                                          : i > 4
                                          ? context.kb.violet
                                          : context.kb.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            () => change(() => picked = date),
                            color: selected
                                ? context.kb.violet
                                : context.kb.paper,
                          ),
                        ),
                );
              }),
            ),
          gap(16),
          const Divider(),
          gap(8),
          ListTile(
            title: Text(dateLabel(dayKey(picked))),
            trailing: context.kb.iconAction(
              LucideIcons.plus,
              'Создать дело на дату',
              () => create('activity', initial: {'due_on': dayKey(picked)}),
            ),
          ),
          if (due.isEmpty) const Text('На этот день ничего не запланировано'),
          for (final r in due)
            ListTile(
              leading: context.kb.symbol(r['kind']),
              title: Text(r['title']),
              subtitle: Text(db.name(r['owner_id'])),
              onTap: () => showEntry(r['id']),
            ),
        ],
      ),
      action: TextButton(
        onPressed: () => change(() {
          month = DateTime.now();
          picked = month;
        }),
        child: const Text('Сегодня'),
      ),
    );
  }

  Widget mail() {
    final people = db.kind('contact').where((c) => c['email'] != null);
    return toolPage(
      Column(
        children: [
          ListTile(
            leading: context.kb.symbol('mail'),
            title: const Text('Написать письмо'),
            subtitle: const Text('Откроется почтовое приложение устройства'),
            onTap: () => openUrl(context, Uri(scheme: 'mailto', path: '')),
          ),
          const Divider(),
          for (final p in people)
            ListTile(
              title: Text(p['title']),
              subtitle: Text(p['email']),
              trailing: context.kb.iconAction(
                LucideIcons.send,
                'Написать',
                () => openUrl(context, Uri(scheme: 'mailto', path: p['email'])),
              ),
              onTap: () => showEntry(p['id']),
            ),
          if (people.isEmpty)
            context.kb.emptyView(
              description: 'Укажите почту в карточке контакта.',
              action: TextButton(
                onPressed: () => create('contact'),
                child: const Text('Добавить контакт'),
              ),
            ),
        ],
      ),
    );
  }

  Widget stats() {
    final group = <String, num>{};
    for (final r in db.live) {
      if (stat == 'time' && r['kind'] != 'time') continue;
      if (stat == 'amount' && r['kind'] != 'deal') continue;
      if (stat == 'status' && !['activity', 'task'].contains(r['kind'])) {
        continue;
      }
      final key = stat == 'time'
          ? db.name(r['owner_id'])
          : stages[r['status']]!;
      group[key] =
          (group[key] ?? 0) +
          (stat == 'status'
              ? 1
              : num.tryParse('${r[stat == 'time' ? 'minutes' : 'amount']}') ??
                    0);
    }
    final maxValue = group.values.fold<num>(1, math.max);
    final unit = stat == 'amount'
        ? ' ₽'
        : stat == 'time'
        ? ' мин'
        : '';
    return toolPage(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: stat,
            decoration: const InputDecoration(labelText: 'Отчёт'),
            items: const [
              DropdownMenuItem(
                value: 'status',
                child: Text('Статусы дел и задач'),
              ),
              DropdownMenuItem(
                value: 'amount',
                child: Text('Суммы сделок по статусам'),
              ),
              DropdownMenuItem(
                value: 'time',
                child: Text('Время по сотрудникам'),
              ),
            ],
            onChanged: (v) => change(() => stat = v!),
          ),
          gap(26),
          if (group.isEmpty)
            context.kb.emptyView()
          else ...[
            Text(
              'Итого   ${group.values.reduce((a, b) => a + b)}$unit',
              style: context.kb.style(23, weight: FontWeight.w800),
            ),
            gap(25),
            for (final pair in group.entries) ...[
              Row(
                children: [
                  Expanded(child: Text(pair.key)),
                  Text('${pair.value}$unit'),
                ],
              ),
              gap(8),
              LinearProgressIndicator(
                value: pair.value / maxValue,
                minHeight: 12,
                borderRadius: curve(10),
                color: context.kb.violet,
                backgroundColor: context.kb.lilac,
              ),
              gap(22),
            ],
          ],
        ],
      ),
    );
  }

  Widget settings() => toolPage(
    Column(
      children: [
        ListTile(
          leading: context.kb.person(db, db.me),
          title: Text(db.name(db.me)),
          subtitle: Text(db.staff[db.me]?['employee_role'] ?? ''),
        ),
        const Divider(),
        SwitchListTile(
          value: context.kb.dark,
          onChanged: (v) => ThemeController.instance.setMode(
            v ? ThemeMode.dark : ThemeMode.light,
          ),
          title: const Text('Тёмная тема'),
          secondary: Icon(context.kb.dark ? LucideIcons.moon : LucideIcons.sun),
        ),
        SwitchListTile(
          value: compact,
          onChanged: (v) => change(() => compact = v),
          title: const Text('Компактные строки таблиц'),
        ),
        SwitchListTile(
          value: folded,
          onChanged: (v) => change(() => folded = v),
          title: const Text('Свернуть меню'),
        ),
        const Divider(),
        for (final t in modules.entries)
          ListTile(
            leading: Icon(icons[t.key]),
            title: Text(t.value),
            trailing: const Icon(LucideIcons.chevron_right),
            onTap: () => go(t.key),
          ),
        const Divider(),
        ListTile(
          title: const Text('Выйти из аккаунта'),
          leading: const Icon(LucideIcons.log_out),
          onTap: leave,
        ),
      ],
    ),
  );
}

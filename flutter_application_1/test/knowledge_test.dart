import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/knowledge/repository.dart';
import 'package:flutter_application_1/knowledge/workspace.dart';

KnowledgeStore sample({bool empty = false, http.Client? client}) {
  final users = [
    'Анна Соколова',
    'Илья Орлов',
    'Софья Лебедева',
    'Михаил Громов',
    'Елена Белова',
  ];
  final names = [
    'Подготовить предложение для «Север»',
    'Согласовать меню для банкета',
    'Обновить памятку для стажёров',
    'Встреча с командой «Маяк»',
    'Проверить договор на поставку',
    'Передать смену новому бармену',
    'Уточнить число гостей',
  ];
  final articles = [
    'Как оформить банкет',
    'Стандарты обслуживания гостей',
    'Чек-лист открытия смены',
    'Работа с бронированиями',
    'Приёмка товара',
    'Стажировка за баром',
    'Меню для мероприятий',
  ];
  RowData row(int id, String kind, String title, int owner) => {
    'id': id,
    'kind': kind,
    'owner_id': owner,
    'title': title,
    'status': ['active', 'planned', 'done'][id % 3],
    'created_at': '2026-12-${18 - (id - 1) % 7}T11:30:00Z',
    'created_by': 1,
    'revision': 1,
    'archived': false,
    'body': 'Материал для команды',
  };
  final values = <RowData>[
    if (!empty)
      for (int i = 0; i < names.length; i++)
        {
          ...row(i + 1, 'activity', names[i], i % users.length + 1),
          'material_id': i + 10,
          'contact_id': i == 0 ? 20 : null,
        },
    for (int i = 0; i < articles.length; i++)
      row(
        i + 10,
        ['guide', 'policy', 'article', 'document'][i % 4],
        articles[i],
        i % users.length + 1,
      ),
    {...row(20, 'contact', 'Алексей Волков', 1), 'phone': '12345'},
    row(21, 'deal', 'Банкет на 60 гостей', 2),
    for (int i = 0; i < 4; i++)
      {...row(i + 25, 'task', 'Смена ${i + 1}', 1), 'status': 'active'},
    row(31, 'message', 'Встреча', 2),
  ];
  return KnowledgeStore(client: client)..apply({
    'admin': true,
    'me': 1,
    'people': <RowData>[
      for (int i = 0; i < users.length; i++)
        {
          'id': i + 1,
          'username': users[i],
          'employee_role': i == 0 ? 'Управляющий' : 'Менеджер',
        },
    ],
    'entries': values,
    'comments': <RowData>[],
    'alerts': <RowData>[
      for (int i = 0; i < 2; i++)
        {
          'id': i,
          'entry_id': 31,
          'kind': 'message',
          'seen': false,
          'actor_id': 2,
        },
    ],
  });
}

void main() {
  test('Find items by knowledge text, linked contact or deal', () {
    final data = sample();
    addTearDown(data.dispose);
    expect(data.matches('волков').length, 2);
    expect(data.matches('ПРИЁМКА').isNotEmpty, isTrue);
    expect(data.matches('60 гостей').single['kind'], 'deal');
  });
  testWidgets('Save the material, status, owner and title in one activity', (
    t,
  ) async {
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.binding.setSurfaceSize(const Size(1240, 740));
    RowData? sent;
    final db = sample(
      client: MockClient((req) async {
        if (req.method == 'POST' && req.url.path == '/kb/entries') {
          sent = jsonDecode(utf8.decode(req.bodyBytes));
          return http.Response('{"id":42}', 200);
        }
        return http.Response(
          '{"me":1,"admin":true,"entries":[],"people":[],"comments":[],"alerts":[]}',
          200,
        );
      }),
    );
    addTearDown(db.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Editor(db: db, kind: 'activity'),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, 'Новое дело');
    Future<void> chooseField(String label, String value) async {
      final field = find.byWidgetPredicate(
        (w) => w is InputDecorator && w.decoration.labelText == label,
      );
      await t.ensureVisible(field);
      await t.pumpAndSettle();
      await t.tap(field);
      await t.pumpAndSettle();
      await t.tap(find.text(value).last);
      await t.pumpAndSettle();
    }

    await chooseField('Ответственный', 'Илья Орлов');
    await chooseField('Статус', 'В работе');
    await chooseField('Материал базы знаний', 'Чек-лист открытия смены');
    await t.tap(find.text('Создать'));
    await t.pumpAndSettle();
    expect(sent, containsPair('title', 'Новое дело'));
    expect(sent, containsPair('owner_id', 2));
    expect(sent, containsPair('status', 'active'));
    expect(sent, containsPair('material_id', 12));
  });

  testWidgets('Desktop sections and global search', (t) async {
    final db = sample();
    addTearDown(db.dispose);
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.binding.setSurfaceSize(const Size(1260, 920));
    await t.pumpWidget(
      MaterialApp(home: KnowledgeSpace(desktop: true, store: db)),
    );
    await t.pumpAndSettle();
    for (final section in [
      'Материалы',
      'Сделки',
      'Контакты',
      'Задачи',
      'Мессенджер',
      'Календарь',
      'Документы',
      'Почта',
      'Проекты',
      'Тайм-трекинг',
      'Сайты',
      'BI Конструктор',
      'Настройки',
    ]) {
      final target = find.text(section).first;
      await t.ensureVisible(target);
      await t.tap(target);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: section);
    }
    await t.tap(find.byTooltip('Глобальный поиск'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'Волков');
    await t.pumpAndSettle();
    expect(find.text('Алексей Волков'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
  for (final width in [360.0, 1024.0, 1440.0]) {
    testWidgets('Workspace at width $width', (t) async {
      final db = sample();
      addTearDown(db.dispose);
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.binding.setSurfaceSize(Size(width, 900));
      await t.pumpWidget(
        MaterialApp(
          home: KnowledgeSpace(desktop: width > 600, store: db),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('База знаний'), findsWidgets);
      if (width > 600) {
        await t.enterText(
          find.byType(TextField).first,
          'Несуществующая запись',
        );
        await t.pumpAndSettle();
        expect(find.text('Нет данных'), findsOneWidget);
        await t.tap(find.text('Сбросить фильтры'));
        await t.pumpAndSettle();
        await t.tap(find.text('Создать'));
        await t.pumpAndSettle();
        await t.tap(find.text('Дело'));
        await t.pumpAndSettle();
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is InputDecorator &&
                w.decoration.labelText == 'Материал базы знаний',
          ),
          findsOneWidget,
        );
      } else {
        await t.tap(find.text('Как оформить банкет'));
        await t.pumpAndSettle();
        expect(find.text('Материал для команды'), findsOneWidget);
        expect(find.text('Создать связанное дело'), findsNothing);
      }
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
}

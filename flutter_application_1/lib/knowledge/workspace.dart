import '../theme/liquid.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api/api_config.dart';

import 'repository.dart';

part 'kit.dart';
part 'editor.dart';
part 'reader.dart';
part 'tools.dart';
part 'board.dart';

const destinations = {
  'kb': 'База знаний',
  'task': 'Задачи',
  'collab': 'Совместная работа',
  'message': 'Мессенджер',
  'calendar': 'Календарь',
  'document': 'Документы',
  'mail': 'Почта',
  'project': 'Проекты',
  'time': 'Тайм-трекинг',
  'site': 'Сайты',
  'bi': 'BI Конструктор',
  'people': 'Сотрудники',
  'settings': 'Настройки',
};
const modules = {
  'schedule': 'График смен',
  'courses': 'Курсы и тесты',
  'menu': 'Меню бара',
  'news': 'Публикации',
};
const tabs = {
  'activity': 'Дела',
  'material': 'Материалы',
  'deal': 'Сделки',
  'contact': 'Контакты',
};
const departments = {
  'activity': 'Все дела',
  'material': 'Все материалы',
  'deal': 'Все сделки',
  'contact': 'Все контакты',
  'task': 'Все задачи',
  'document': 'Документы',
  'project': 'Проекты',
  'time': 'Учёт времени',
  'message': 'Сообщения',
  'site': 'Сайты',
};
const filters = {
  'planned': 'Планированные',
  'active': 'В работе',
  'done': 'Завершённые',
};
const memberTabs = {
  'material': 'База знаний',
  'task': 'Задачи',
  'message': 'Мессенджер',
  'project': 'Проекты',
};

class KnowledgeSpace extends StatefulWidget {
  const KnowledgeSpace({
    super.key,
    this.desktop = false,
    this.store,
    this.service,
    this.signOut,
  });
  final bool desktop;
  final KnowledgeStore? store;
  final Future<void> Function(String)? service;
  final VoidCallback? signOut;
  @override
  State<KnowledgeSpace> createState() => _KnowledgeState();
}

class _KnowledgeState extends State<KnowledgeSpace> {
  late final db = widget.store ?? KnowledgeStore(mobile: !widget.desktop);
  late String section = widget.desktop ? 'kb' : 'material';
  String tab = 'activity', filter = 'all', query = '';
  int? contact, owner;
  String? type;
  bool ascending = false, folded = false, expanded = true, compact = false;
  int page = 0;
  Timer? timer;
  DateTime month = DateTime.now(), picked = DateTime.now();
  String stat = 'status';
  final scaffold = GlobalKey<ScaffoldState>();
  final searchText = TextEditingController();
  String get view => section == 'kb' ? tab : section;
  String get title =>
      destinations[section] ??
      modules[section] ??
      memberTabs[section] ??
      'База знаний';
  int get messages => db.unread.where((e) => e['kind'] == 'message').length;
  int get tasks => db
      .kind('task')
      .where((e) => e['status'] != 'done' && e['owner_id'] == db.me)
      .length;

  @override
  void initState() {
    super.initState();
    if (!db.ready) db.refresh();
    timer = Timer.periodic(const Duration(seconds: 35), (_) {
      if (!db.expired &&
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused) {
        db.refresh();
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    searchText.dispose();
    if (widget.store == null) db.dispose();
    super.dispose();
  }

  void change(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  void clear() {
    filter = 'all';
    type = null;
    owner = null;
    contact = null;
    query = '';
    searchText.clear();
    page = 0;
    ascending = false;
  }

  Future<void> go(String key) async {
    if (scaffold.currentState?.isDrawerOpen == true) Navigator.pop(context);
    if (key == 'people' || modules.containsKey(key)) {
      await widget.service?.call(key);
      if (mounted && key == "people") await db.refresh();
      return;
    }
    change(() {
      if (tabs.containsKey(key) && widget.desktop) {
        tab = key;
        section = 'kb';
      } else {
        section = key;
        if (key == 'kb') tab = 'activity';
      }
      clear();
    });
  }

  Future<void> showEntry(int id) async {
    if (!mounted) return;
    try {
      await db.mark(id);
    } catch (e) {
      if (mounted) notice(context, '$e');
    }
    if (!mounted) return;
    await panel(
      context,
      Reader(db: db, id: id, manage: widget.desktop && db.admin),
    );
  }

  Future<void> create(String kind, {RowData? initial}) async {
    final done = await panel<bool>(
      context,
      Editor(db: db, kind: kind, initial: initial),
    );
    if (done == true && mounted) {
      if (section != 'calendar' && section != 'mail') {
        go(materials.contains(kind) && kind != 'document' ? 'material' : kind);
      } else {
        change(clear);
      }
      notice(context, 'Сохранено');
    }
  }

  Future<void> search() async {
    final result = await panel<int>(context, Finder(db: db));
    if (result != null) await showEntry(result);
  }

  Future<void> inbox() async {
    final id = await panel<int>(context, Inbox(db: db));
    if (id != null) await showEntry(id);
  }

  void leave() {
    if (widget.signOut != null) {
      widget.signOut!();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: context.kb.theme,
    child: Builder(
      builder: (inner) => CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): search,
          const SingleActivator(LogicalKeyboardKey.keyK, meta: true): search,
        },
        child: Focus(
          autofocus: true,
          child: ListenableBuilder(
            listenable: db,
            builder: (context, _) => LayoutBuilder(
              builder: (context, bounds) {
                final drawer = widget.desktop && bounds.maxWidth < 1000;
                final mini = folded;
                final width = drawer || !widget.desktop
                    ? bounds.maxWidth
                    : bounds.maxWidth - (mini ? 78 : 240);
                final narrow = width < 750;
                Widget body;
                if (!db.ready || db.expired || (widget.desktop && !db.admin)) {
                  body = db.error == null && !db.ready
                      ? const Center(child: CircularProgressIndicator())
                      : context.kb.emptyView(
                          title: 'Нет доступа к разделу',
                          description: db.error ?? 'Войдите как руководитель',
                          action: TextButton(
                            onPressed: db.expired || db.ready
                                ? leave
                                : db.refresh,
                            child: Text(
                              db.expired || db.ready
                                  ? 'Вернуться'
                                  : 'Повторить',
                            ),
                          ),
                        );
                } else {
                  body = Column(
                    children: [
                      if (widget.desktop)
                        desktopTop(drawer, narrow)
                      else
                        phoneTop(),
                      if (db.error != null)
                        Material(
                          color: context.kb.dark
                              ? const Color(0xff5d422f)
                              : const Color(0xfffff0dd),
                          child: ListTile(
                            dense: true,
                            title: Text(db.error!),
                            trailing: context.kb.iconAction(
                              LucideIcons.refresh_cw,
                              'Повторить',
                              db.refresh,
                            ),
                          ),
                        ),
                      Expanded(
                        child: Rise(
                          key: ValueKey(view),
                          distance: 9,
                          ms: 260,
                          child: section == 'calendar'
                              ? calendar()
                              : section == 'bi'
                              ? stats()
                              : section == 'settings'
                              ? settings()
                              : section == 'mail'
                              ? mail()
                              : board(narrow || !widget.desktop),
                        ),
                      ),
                      if (!widget.desktop) phoneTabs(),
                    ],
                  );
                }
                return Scaffold(
                  key: scaffold,
                  drawer: drawer
                      ? Drawer(width: 251, child: sidebar(false))
                      : null,
                  body: SafeArea(
                    child: Row(
                      children: [
                        if (!drawer && widget.desktop) sidebar(mini),
                        Expanded(child: body),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
  Widget sidebar(bool mini) {
    Widget item(String key) {
      final selected = section == key;
      final count = key == 'task'
          ? tasks
          : key == 'message'
          ? messages
          : 0;
      final c = selected
          ? (context.kb.dark ? const Color(0xffffb576) : Colors.white)
          : context.kb.sidebarText;
      final group = key == 'collab';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: touch(
          AnimatedContainer(
            duration: motion(context, 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: selected
                  ? (context.kb.dark
                        ? const Color(0x24ff9854)
                        : const Color(0x485f4ad8))
                  : Colors.transparent,
              border: Border.all(
                color: selected
                    ? (context.kb.dark
                          ? const Color(0x40ffac72)
                          : const Color(0x557165db))
                    : Colors.transparent,
              ),
              borderRadius: curve(22),
            ),
            height: 43,
            padding: EdgeInsets.symmetric(horizontal: mini ? 0 : 12),
            child: Row(
              mainAxisAlignment: mini
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Badge(
                  isLabelVisible: count > 0 && mini,
                  backgroundColor: const Color(0xffff796f),
                  child: Icon(icons[key], size: 19, color: c),
                ),
                if (!mini) ...[
                  gap(12),
                  Expanded(
                    child: context.kb.caption(
                      destinations[key]!,
                      color: c,
                      size: group ? 13 : 14,
                      weight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  if (count > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xffed666c),
                        borderRadius: curve(20),
                      ),
                      child: context.kb.caption(
                        '$count',
                        size: 11,
                        color: Colors.white,
                        weight: FontWeight.w800,
                      ),
                    ),
                  if (group)
                    Icon(
                      expanded
                          ? LucideIcons.chevron_up
                          : LucideIcons.chevron_down,
                      color: c,
                      size: 15,
                    ),
                ],
              ],
            ),
          ),
          group ? () => change(() => expanded = !expanded) : () => go(key),
          tip: mini ? destinations[key] : null,
          radius: 22,
        ),
      );
    }

    Widget divider() => const Padding(
      padding: EdgeInsets.symmetric(vertical: 11, horizontal: 8),
      child: Divider(color: Color(0x24ffffff)),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.kb.dark ? const Color(0xff30283f) : const Color(0xff292843),
            context.kb.navy,
            context.kb.navy,
          ],
        ),
      ),
      child: SizedBox(
        width: mini ? 78 : 240,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: mini ? 10 : 13),
          child: Column(
            children: [
              SizedBox(
                height: 81,
                child: Row(
                  mainAxisAlignment: mini
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    if (!mini) gap(10),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: context.kb.logo(compact: mini),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 6),
                  children: [
                    item('kb'),
                    item('task'),
                    divider(),
                    item('collab'),
                    AnimatedSize(
                      alignment: Alignment.topCenter,
                      curve: Curves.easeOutCubic,
                      duration: motion(context, 240),
                      child: expanded
                          ? Column(
                              children: [
                                for (final key in [
                                  'message',
                                  'calendar',
                                  'document',
                                  'mail',
                                ])
                                  item(key),
                              ],
                            )
                          : const SizedBox(width: double.infinity, height: 0),
                    ),
                    divider(),
                    for (final key in [
                      'project',
                      'time',
                      'site',
                      'bi',
                      'people',
                    ])
                      item(key),
                  ],
                ),
              ),
              divider(),
              PopupMenuButton<String>(
                tooltip: 'Сервисы бара',
                onSelected: go,
                itemBuilder: (_) => context.kb.menuItems(modules),
                child: SizedBox(
                  height: 42,
                  child: Row(
                    mainAxisAlignment: mini
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start,
                    children: [
                      if (!mini) gap(12),
                      Icon(
                        LucideIcons.layout_grid,
                        size: 19,
                        color: context.kb.sidebarText,
                      ),
                      if (!mini) ...[
                        gap(12),
                        Expanded(
                          child: context.kb.caption(
                            'Сервисы бара',
                            size: 14,
                            color: context.kb.sidebarText,
                          ),
                        ),
                        const Icon(
                          LucideIcons.chevron_up,
                          size: 15,
                          color: Colors.white70,
                        ),
                        gap(12),
                      ],
                    ],
                  ),
                ),
              ),
              item('settings'),
              gap(14),
            ],
          ),
        ),
      ),
    );
  }

  Widget bell() => IconButton(
    tooltip: 'Уведомления',
    onPressed: inbox,
    icon: Badge(
      isLabelVisible: db.unread.isNotEmpty,
      backgroundColor: const Color(0xffee6b72),
      child: Icon(LucideIcons.bell, size: 21, color: context.kb.ink),
    ),
  );
  Widget desktopTop(bool drawer, bool narrow) => Container(
    height: 70,
    padding: EdgeInsets.symmetric(horizontal: narrow ? 12 : 26),
    decoration: BoxDecoration(
      color: context.kb.surface.withValues(alpha: .62),
      border: Border(
        bottom: BorderSide(color: context.kb.line.withValues(alpha: .45)),
      ),
    ),
    child: Row(
      children: [
        context.kb.iconAction(
          drawer ? LucideIcons.menu : LucideIcons.panel_left,
          'Меню',
          () {
            if (drawer) {
              scaffold.currentState?.openDrawer();
            } else {
              change(() => folded = !folded);
            }
          },
        ),
        gap(narrow ? 6 : 15),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 510),
              child: searchBox(short: narrow),
            ),
          ),
        ),
        gap(8),
        const ThemeModeButton(),
        if (!narrow)
          context.kb.iconAction(LucideIcons.refresh_cw, 'Обновить', db.refresh),
        bell(),
        if (!narrow)
          SizedBox(
            height: 27,
            child: VerticalDivider(width: 36, color: context.kb.line),
          ),
        gap(5),
        PopupMenuButton<String>(
          tooltip: 'Профиль',
          onSelected: (key) => key == 'out' ? leave() : go(key),
          itemBuilder: (_) =>
              context.kb.menuItems({'settings': 'Настройки', 'out': 'Выйти'}),
          child: Row(
            children: [
              context.kb.person(db, db.me, size: 36),
              if (!narrow) ...[
                gap(10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 148),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      context.kb.caption(
                        db.name(db.me),
                        color: context.kb.ink,
                        size: 14,
                        weight: FontWeight.w800,
                      ),
                      context.kb.caption(
                        db.staff[db.me]?['employee_role'] ?? '',
                        size: 12,
                      ),
                    ],
                  ),
                ),
                gap(10),
                const Icon(LucideIcons.chevron_down, size: 16),
              ],
            ],
          ),
        ),
      ],
    ),
  );
  Widget searchBox({bool short = false}) => touch(
    Container(
      height: 41,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: context.kb.card(
        color: context.kb.paper.withValues(alpha: .77),
        radius: 24,
        edge: context.kb.line.withValues(alpha: .62),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.search, size: 18),
          gap(10),
          Expanded(
            child: context.kb.caption(
              short ? 'Поиск' : 'Поиск по базе, сделкам и контактам',
              size: 13,
            ),
          ),
          if (!short)
            Container(
              decoration: context.kb.card(radius: 6),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: context.kb.caption('Ctrl K', size: 11),
            ),
        ],
      ),
    ),
    search,
    tip: 'Глобальный поиск',
    radius: 24,
  );

  Widget phoneTop() => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: context.kb.dark
            ? const [AppColors.surface, Color(0xff503d58)]
            : const [Color(0xfff0edff), Color(0xffffe8f0)],
      ),
    ),
    child: Stack(
      children: [
        if (MediaQuery.sizeOf(context).width >= 392)
          const Positioned(
            right: 131,
            top: 13,
            height: 44,
            width: 90,
            child: ClipRect(child: CustomPaint(painter: BookArt())),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(5, 11, 8, 11),
          child: Row(
            children: [
              context.kb.iconAction(LucideIcons.arrow_left, 'Назад', leave),
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    style: context.kb.style(
                      21,
                      weight: FontWeight.w800,
                      spacing: -.7,
                    ),
                  ),
                ),
              ),
              if (MediaQuery.sizeOf(context).width >= 392)
                const SizedBox(width: 72),
              const ThemeModeButton(),
              context.kb.iconAction(LucideIcons.search, 'Поиск', search),
              bell(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget phoneTabs() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 5, 12, 10),
    child: FloatingGlass(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                alignment: Alignment(
                  2 *
                          memberTabs.keys.toList().indexOf(section) /
                          (memberTabs.length - 1) -
                      1,
                  0,
                ),
                duration: motion(context, 350),
                curve: Curves.easeOutCubic,
                child: FractionallySizedBox(
                  widthFactor: 1 / memberTabs.length,
                  heightFactor: 1,
                  child: const LiquidPill(
                    tone: Gel.clear,
                    interactive: false,
                    child: SizedBox.expand(),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final t in memberTabs.keys)
                  Expanded(
                    child: touch(
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 2,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Badge(
                              isLabelVisible: t == 'message' && messages > 0,
                              child: Icon(
                                icons[t],
                                color: t == section
                                    ? context.kb.active
                                    : context.kb.muted,
                                size: 21,
                              ),
                            ),
                            gap(4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: context.kb.caption(
                                switch (t) {
                                  'material' => 'База',
                                  'message' => 'Сообщения',
                                  _ => memberTabs[t]!,
                                },
                                size: 11.5,
                                color: t == section
                                    ? context.kb.active
                                    : context.kb.muted,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      () => go(t),
                      radius: 28,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Future<T?> panel<T>(BuildContext context, Widget child) {
  final narrow = MediaQuery.sizeOf(context).width < 660;
  return showDialog<T>(
    context: context,
    useSafeArea: false,
    animationStyle: AnimationStyle(
      duration: motion(context, 240),
      reverseDuration: motion(context, 170),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    barrierColor: const Color(0x80201b30),
    builder: (c) {
      final inner = Theme(
        data: context.kb.theme,
        child: ClipRRect(
          borderRadius: narrow ? BorderRadius.zero : curve(26),
          child: child,
        ),
      );
      if (narrow) return Material(child: SafeArea(child: inner));
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 28),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 620,
            maxHeight: math.min(800, MediaQuery.sizeOf(c).height - 56),
          ),
          child: inner,
        ),
      );
    },
  );
}

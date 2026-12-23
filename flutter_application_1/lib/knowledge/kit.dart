part of 'workspace.dart';

const icons = <String, IconData>{
  'kb': LucideIcons.book_open,
  'activity': LucideIcons.list_checks,
  'task': LucideIcons.square_check,
  'article': LucideIcons.file_text,
  'guide': LucideIcons.list_ordered,
  'policy': LucideIcons.shield_check,
  'document': LucideIcons.files,
  'material': LucideIcons.library,
  'deal': LucideIcons.handshake,
  'contact': LucideIcons.contact,
  'collab': LucideIcons.users_round,
  'message': LucideIcons.message_circle,
  'calendar': LucideIcons.calendar_days,
  'mail': LucideIcons.mail,
  'project': LucideIcons.folder_kanban,
  'time': LucideIcons.timer,
  'site': LucideIcons.panels_top_left,
  'bi': LucideIcons.chart_no_axes_combined,
  'people': LucideIcons.users,
  'settings': LucideIcons.settings,
  'archive': LucideIcons.archive,
  'news': LucideIcons.megaphone,
  'schedule': LucideIcons.calendar_range,
  'courses': LucideIcons.graduation_cap,
  'menu': LucideIcons.utensils,
  'alerts': LucideIcons.bell,
  'all': LucideIcons.layout_grid,
};
const _months = [
  'янв',
  'фев',
  'мар',
  'апр',
  'мая',
  'июн',
  'июл',
  'авг',
  'сен',
  'окт',
  'ноя',
  'дек',
];
const _longMonths = [
  'Январь',
  'Февраль',
  'Март',
  'Апрель',
  'Май',
  'Июнь',
  'Июль',
  'Август',
  'Сентябрь',
  'Октябрь',
  'Ноябрь',
  'Декабрь',
];
String dayKey(DateTime d) => d.toIso8601String().substring(0, 10);
String dateLabel(dynamic raw, {bool clock = false}) {
  final d = DateTime.tryParse('$raw')?.toLocal();
  if (d == null) return '—';
  return '${d.day} ${_months[d.month - 1]} ${d.year}${clock ? ", ${d.toString().substring(11, 16)}" : ""}';
}

Widget gap([double n = 12]) => SizedBox(width: n, height: n);
BorderRadius curve([double n = 12]) => BorderRadius.circular(n);
void notice(BuildContext c, String text) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Widget touch(
  Widget child,
  VoidCallback? onTap, {
  double radius = 10,
  Color? color,
  String? tip,
}) {
  final w = Material(
    color: color ?? Colors.transparent,
    borderRadius: curve(radius),
    child: InkWell(onTap: onTap, borderRadius: curve(radius), child: child),
  );
  return tip == null ? w : Tooltip(message: tip, child: w);
}

extension _KnowledgeColors on BuildContext {
  _Palette get kb => Theme.of(this).brightness == Brightness.dark
      ? _Palette.night
      : _Palette.day;
}

class _Palette {
  _Palette(this.dark);
  final bool dark;
  static final night = _Palette(true);
  static final day = _Palette(false);

  Color get ink => dark ? AppColors.text : const Color(0xff20253c);
  Color get muted => dark ? AppColors.textMuted : const Color(0xff657088);
  Color get line => dark ? AppColors.line : const Color(0xffe6e8f0);
  Color get violet => dark ? AppColors.accentSoft : const Color(0xff6852da);
  Color get paper => dark ? AppColors.background : const Color(0xfff6f7fb);
  Color get surface => dark ? AppColors.surface : Colors.white;
  Color get green => dark ? AppColors.success : const Color(0xff108960);
  Color get error => dark ? AppColors.error : const Color(0xffbd3055);
  Color get navy => dark ? const Color(0xff241f32) : const Color(0xff20233a);
  Color get lilac => dark ? AppColors.surfaceElevated : const Color(0xfff0edff);
  Color get onAccent => dark ? const Color(0xff241f32) : Colors.white;
  Color get active => dark ? AppColors.accent : violet;
  Color get frost => dark ? const Color(0xff362f49) : const Color(0xfff8f9fc);
  Color get sidebarText => dark ? AppColors.textMuted : const Color(0xffc7cde0);

  late final shades = <String, Color>{
    'contact': dark ? const Color(0xff93d4ff) : const Color(0xff2476be),
    'task': dark ? const Color(0xffa4cdff) : const Color(0xff3378c9),
    'deal': dark ? AppColors.warning : const Color(0xffce7619),
    'project': green,
    'document': dark ? AppColors.error : const Color(0xffcc5264),
    'guide': green,
    'policy': dark ? AppColors.accent : const Color(0xffb86322),
    'message': green,
  };
  TextStyle style(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w600,
    double spacing = 0,
  }) => TextStyle(
    fontFamily: 'Manrope',
    fontSize: size,
    color: color ?? ink,
    fontWeight: weight,
    letterSpacing: spacing,
  );
  Text caption(
    String s, {
    Color? color,
    double size = 13,
    FontWeight weight = FontWeight.w500,
    int lines = 1,
  }) => Text(
    s,
    style: style(size, color: color ?? muted, weight: weight),
    maxLines: lines,
    overflow: TextOverflow.ellipsis,
  );
  BoxDecoration card({
    Color? color,
    double radius = 16,
    bool shadow = false,
    Color? edge,
  }) => BoxDecoration(
    color: color ?? surface,
    borderRadius: curve(radius),
    border: Border.all(color: edge ?? line.withValues(alpha: .58)),
    boxShadow: shadow
        ? [
            const BoxShadow(
              color: Color(0x080c1639),
              blurRadius: 18,
              offset: Offset(0, 4),
            ),
          ]
        : null,
  );

  late final ThemeData theme = _buildTheme();
  ThemeData _buildTheme() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: violet,
          brightness: dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: violet,
          onPrimary: onAccent,
          onSurfaceVariant: muted,
          outlineVariant: line,
          surfaceContainerHighest: lilac,
          surfaceContainer: surface,
          error: error,
          surface: surface,
          onSurface: ink,
          outline: line,
          secondary: green,
        );
    OutlineInputBorder edge(Color c) => OutlineInputBorder(
      borderRadius: curve(17),
      borderSide: BorderSide(color: c),
    );
    return ThemeData(
      fontFamily: 'Manrope',
      splashFactory: NoSplash.splashFactory,
      colorScheme: scheme,
      scaffoldBackgroundColor: paper,
      dividerColor: line,
      dividerTheme: DividerThemeData(
        thickness: 1,
        space: 1,
        color: line.withValues(alpha: .52),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        scrolledUnderElevation: 0,
        titleTextStyle: style(18, weight: FontWeight.w800),
        centerTitle: false,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: curve(14),
          side: BorderSide(color: line),
        ),
        textStyle: style(14),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: curve(26)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: (dark ? paper : surface).withValues(alpha: .73),
        hintStyle: style(14, color: muted, weight: FontWeight.w500),
        labelStyle: style(14, color: muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        prefixIconColor: muted,
        border: edge(line),
        enabledBorder: edge(line.withValues(alpha: .66)),
        focusedBorder: edge(violet),
        errorBorder: edge(error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: gelButton(tone: dark ? Gel.orange : Gel.iris, family: 'Manrope'),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: gelButton(
          tone: Gel.clear,
          family: 'Manrope',
        ).copyWith(foregroundColor: WidgetStatePropertyAll(ink)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: violet,
          textStyle: style(14, weight: FontWeight.w700),
        ),
      ),
      iconTheme: IconThemeData(size: 19, color: muted),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: navy,
        contentTextStyle: style(14, color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: curve()),
      ),
    );
  }

  Widget iconAction(
    IconData icon,
    String name,
    VoidCallback action, {
    Color? color,
  }) => IconButton(
    tooltip: name,
    icon: Icon(icon, size: 19, color: color ?? muted),
    onPressed: action,
  );
  Widget symbol(String kind, {double size = 38}) {
    final tone = shades[kind] ?? violet;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: curve(size * .3),
        color: tone.withValues(alpha: .1),
      ),
      child: Icon(
        icons[kind] ?? LucideIcons.file_text,
        color: tone,
        size: size * .51,
      ),
    );
  }

  Widget person(KnowledgeStore store, int? id, {double size = 32}) {
    final name = store.name(id);
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((x) => x.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first)
        .join()
        .toUpperCase();
    final color = [
      violet,
      green,
      dark ? const Color(0xff9ec7ff) : const Color(0xff366ec5),
      dark ? AppColors.error : const Color(0xffbd5e78),
      dark ? AppColors.warning : const Color(0xff9a5c1f),
    ][(id ?? 0) % 5];
    final url = store.staff[id]?['avatar'];
    return CircleAvatar(
      radius: size / 2,
      foregroundImage: url == null
          ? null
          : NetworkImage('${ApiConfig.baseUrl}$url'),
      backgroundColor: Color.alphaBlend(color.withValues(alpha: .14), surface),
      child: Text(
        initials,
        style: style(size * .36, color: color, weight: FontWeight.w800),
      ),
    );
  }

  Widget pill(String label, Color c, {bool dot = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: c.withValues(alpha: .095),
      borderRadius: curve(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dot) ...[Icon(Icons.circle, size: 7, color: c), gap(6)],
        caption(label, color: c, size: 12, weight: FontWeight.w700),
      ],
    ),
  );
  Widget stage(RowData r) {
    final s = r['status'];
    return pill(
      stages[s] ?? '',
      s == 'done'
          ? green
          : s == 'active'
          ? (dark ? const Color(0xffa4cdff) : const Color(0xff306fca))
          : (dark ? AppColors.warning : const Color(0xff886029)),
      dot: true,
    );
  }

  Widget logo({bool compact = false}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        height: 36,
        width: 36,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [Color(0xffffb16e), AppColors.accent]
                : const [Color(0xffaa98ff), Color(0xff6751e9)],
          ),
          borderRadius: curve(11),
        ),
        child: Icon(LucideIcons.layers, color: onAccent, size: 24),
      ),
      if (!compact) ...[
        gap(11),
        Text(
          'Контакт Бар',
          style: style(
            19,
            color: Colors.white,
            weight: FontWeight.w800,
            spacing: -.6,
          ),
        ),
      ],
    ],
  );
  Widget emptyView({
    String title = 'Нет данных',
    String? description,
    Widget? action,
  }) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 126,
            height: 94,
            child: CustomPaint(painter: _BlankPage(dark)),
          ),
          gap(12),
          Text(title, style: style(20, weight: FontWeight.w800, spacing: -.4)),
          if (description != null) ...[
            gap(7),
            Text(
              description,
              textAlign: TextAlign.center,
              style: style(14, color: muted, weight: FontWeight.w500),
            ),
          ],
          if (action != null) ...[gap(12), action],
        ],
      ),
    ),
  );

  List<PopupMenuEntry<String>> menuItems(Map<String, String> items) => [
    for (final t in items.entries)
      PopupMenuItem(
        value: t.key,
        child: Row(
          children: [
            Icon(
              icons[t.key] ??
                  (t.key == 'out' ? LucideIcons.log_out : LucideIcons.circle),
              size: 17,
              color: violet,
            ),
            gap(11),
            Flexible(child: Text(t.value, style: style(14))),
          ],
        ),
      ),
  ];
}

class _BlankPage extends CustomPainter {
  const _BlankPage(this.dark);
  final bool dark;
  @override
  void paint(Canvas c, Size size) {
    final p = Paint()
      ..color = dark ? AppColors.surfaceElevated : const Color(0xfff2efff);
    c.drawOval(const Rect.fromLTWH(12, 9, 102, 82), p);
    c.drawOval(
      const Rect.fromLTWH(32, 82, 66, 8),
      p..color = dark ? AppColors.background : const Color(0xffe4defb),
    );
    final page = Path()
      ..moveTo(43, 11)
      ..lineTo(72, 11)
      ..lineTo(89, 28)
      ..lineTo(89, 76)
      ..quadraticBezierTo(89, 82, 83, 82)
      ..lineTo(43, 82)
      ..quadraticBezierTo(37, 82, 37, 76)
      ..lineTo(37, 17)
      ..quadraticBezierTo(37, 11, 43, 11)
      ..close();
    c.drawPath(page, p..color = dark ? AppColors.surface : Colors.white);
    c.drawPath(
      Path()
        ..moveTo(72, 11)
        ..lineTo(72, 28)
        ..lineTo(89, 28)
        ..close(),
      p..color = dark ? AppColors.line : const Color(0xffd7ceff),
    );
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = dark ? AppColors.accentSoft : const Color(0xff9b8bea)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    c.drawPath(page, p);
    c.drawPath(
      Path()
        ..moveTo(72, 12)
        ..lineTo(72, 24)
        ..quadraticBezierTo(72, 28, 76, 28)
        ..lineTo(88, 28),
      p,
    );
    c.drawLine(const Offset(55, 43), const Offset(71, 59), p..strokeWidth = 4);
    c.drawLine(const Offset(55, 59), const Offset(71, 43), p);
    for (final a in [const Offset(17, 30), const Offset(109, 59)]) {
      c.drawLine(
        a - const Offset(4, 0),
        a + const Offset(4, 0),
        p..strokeWidth = 2,
      );
      c.drawLine(a - const Offset(0, 4), a + const Offset(0, 4), p);
    }
    c.drawCircle(const Offset(100, 16), 3, p..color = const Color(0xfff4b994));
    c.drawCircle(
      const Offset(24, 70),
      2,
      p..color = dark ? AppColors.accentSoft : const Color(0xff9b8bea),
    );
  }

  @override
  bool shouldRepaint(_BlankPage old) => dark != old.dark;
}

// Vector artwork is rendered at the header's actual scale.
class BookArt extends CustomPainter {
  const BookArt();
  @override
  void paint(Canvas c, Size size) {
    final s = size.height / 150;
    c.save();
    c.translate(size.width - 350 * s, 0);
    c.scale(s);
    final p = Paint();
    for (var i = 0; i < 13; i++) {
      final x = i * 6.0;
      c.drawPath(
        Path()
          ..moveTo(-440, 165 + x * .15)
          ..cubicTo(-30, 168 - x, 18, 26 + x, 166, 64 + x * .6)
          ..cubicTo(315, 113 + x, 349, -32 + x, 430, -4 + x),
        p
          ..style = PaintingStyle.stroke
          ..shader =
              const LinearGradient(
                colors: [Color(0x007d63d9), Color(0x267d63d9)],
              ).createShader(
                Rect.fromLTWH(
                  350 - size.width / s,
                  0,
                  math.min(200, size.width / s * .52),
                  150,
                ),
              )
          ..strokeWidth = .85,
      );
    }
    p.shader = null;
    void sparkle(double x, double y, double n, Color color) {
      c.save();
      c.translate(x, y);
      c.scale(n);
      final path = Path()
        ..moveTo(0, -1)
        ..quadraticBezierTo(.1, -.12, 1, 0)
        ..quadraticBezierTo(.1, .12, 0, 1)
        ..quadraticBezierTo(-.1, .12, -1, 0)
        ..quadraticBezierTo(-.1, -.12, 0, -1);
      c.drawPath(
        path,
        p
          ..style = PaintingStyle.fill
          ..color = color,
      );
      c.restore();
    }

    sparkle(83, 49, 10, const Color(0xff9676ed));
    sparkle(273, 96, 7, const Color(0xffad83e4));
    sparkle(252, 24, 9, const Color(0xffffae76));
    sparkle(64, 85, 4, const Color(0xffc19ddf));
    sparkle(300, 63, 4, Colors.white);
    c.translate(185, 75);
    c.rotate(-.16);
    c.drawOval(
      const Rect.fromLTWH(-74, 38, 148, 18),
      p
        ..color = const Color(0x35864bbf)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    p.maskFilter = null;
    for (final dir in [-1, 1]) {
      c.save();
      c.scale(dir.toDouble(), 1);
      final cover = Path()
        ..moveTo(0, -21)
        ..quadraticBezierTo(31, -36, 77, -27)
        ..lineTo(85, 39)
        ..quadraticBezierTo(85, 46, 78, 45)
        ..quadraticBezierTo(32, 38, 0, 53)
        ..close();
      c.drawPath(cover, p..color = const Color(0xff5746bb));
      c.translate(0, -5);
      c.drawPath(cover, p..color = const Color(0xff8871f3));
      for (int i = 0; i < 4; i++) {
        final dy = 6.0 * i;
        final page = Path()
          ..moveTo(0, -18)
          ..quadraticBezierTo(26, -38 - dy, 72.0 - i * 4, -30 - dy)
          ..lineTo(78.0 - i * 4, 38 - dy)
          ..quadraticBezierTo(39, 29 - dy, 0, 47)
          ..close();
        p.shader = LinearGradient(
          colors: i == 3
              ? [
                  const Color(0xffc4b8ff),
                  Colors.white,
                  dir == -1 ? const Color(0xfff3eeff) : const Color(0xffe6dfff),
                ]
              : [const Color(0xffb7a5ed), const Color(0xffeeeaff)],
        ).createShader(const Rect.fromLTWH(0, 0, 76, 1));
        c.drawPath(page, p);
        p.shader = null;
        c.drawPath(
          page,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .85
            ..color = const Color(0xffcfc1fa),
        );
      }
      if (dir == -1) {
        for (int i = 0; i < 4; i++) {
          final y = 1 + i * 10.0;
          c.drawPath(
            Path()
              ..moveTo(14, y)
              ..quadraticBezierTo(30, y - 11, 49, y - 10),
            Paint()
              ..color = const Color(0xffc9c0f1)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6
              ..strokeCap = StrokeCap.round,
          );
        }
      } else {
        c.drawPath(
          Path()
            ..moveTo(30, -43)
            ..lineTo(43, -46)
            ..lineTo(47, -3)
            ..lineTo(40, -8)
            ..lineTo(34, 0)
            ..close(),
          p..color = const Color(0xffff9969),
        );
      }
      c.restore();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(BookArt old) => false;
}

class AdminAccess extends StatefulWidget {
  const AdminAccess({
    super.key,
    required this.email,
    required this.password,
    required this.submit,
    required this.error,
    required this.loading,
  });
  final TextEditingController email, password;
  final VoidCallback submit;
  final String? error;
  final bool loading;
  @override
  State<AdminAccess> createState() => _AdminAccessState();
}

class _AdminAccessState extends State<AdminAccess> {
  bool hide = true;
  @override
  Widget build(BuildContext context) => Theme(
    data: context.kb.theme,
    child: Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: context.kb.dark
                ? const [
                    Color(0xff4a3b60),
                    AppColors.background,
                    Color(0xff342939),
                  ]
                : const [
                    Color(0xffeeebff),
                    Color(0xfff9f8ff),
                    Color(0xfff9ebf5),
                  ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 432),
              clipBehavior: Clip.antiAlias,
              decoration: glass(context, radius: 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 130,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [context.kb.navy, const Color(0xff423563)],
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(top: 23, left: 26, child: context.kb.logo()),
                        Positioned(
                          left: 26,
                          bottom: 23,
                          child: context.kb.caption(
                            'База знаний и CRM',
                            color: const Color(0xffd5cdff),
                            size: 14,
                          ),
                        ),
                        if (MediaQuery.sizeOf(context).width > 420)
                          const Positioned(
                            right: -44,
                            top: 2,
                            width: 235,
                            height: 126,
                            child: ClipRect(
                              child: CustomPaint(painter: BookArt()),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(27),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Вход в панель',
                                  style: context.kb.style(
                                    24,
                                    weight: FontWeight.w800,
                                    spacing: -.7,
                                  ),
                                ),
                              ),
                              const ThemeModeButton(),
                            ],
                          ),
                          gap(20),
                          TextField(
                            controller: widget.email,
                            autofillHints: const [AutofillHints.username],
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Почта или логин',
                              prefixIcon: Icon(LucideIcons.user),
                            ),
                          ),
                          gap(16),
                          TextField(
                            controller: widget.password,
                            autofillHints: const [AutofillHints.password],
                            obscureText: hide,
                            onSubmitted: (_) {
                              if (!widget.loading) widget.submit();
                            },
                            decoration: InputDecoration(
                              labelText: 'Пароль',
                              prefixIcon: const Icon(LucideIcons.lock),
                              suffixIcon: context.kb.iconAction(
                                hide ? LucideIcons.eye : LucideIcons.eye_off,
                                'Показать или скрыть пароль',
                                () => setState(() => hide = !hide),
                              ),
                            ),
                          ),
                          if (widget.error != null) ...[
                            gap(12),
                            Text(
                              widget.error!,
                              style: context.kb.style(
                                13,
                                color: context.kb.error,
                              ),
                            ),
                          ],
                          gap(22),
                          FilledButton(
                            onPressed: widget.loading ? null : widget.submit,
                            child: Text(widget.loading ? 'Вход…' : 'Войти'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

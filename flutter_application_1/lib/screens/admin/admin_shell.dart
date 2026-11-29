import 'package:flutter/material.dart';
import 'package:flutter_application_1/theme/theme_controller.dart';
import 'schedule_grid_screen.dart';
import 'tests_admin_screen.dart';
import 'employees_admin_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  void _openThemeSettings() {
    final current = ThemeController.instance.mode;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text('Тема', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                _themeTile(ctx, ThemeMode.system, 'Как в системе', Icons.brightness_auto, current),
                _themeTile(ctx, ThemeMode.light, 'Светлая', Icons.light_mode_outlined, current),
                _themeTile(ctx, ThemeMode.dark, 'Тёмная', Icons.dark_mode_outlined, current),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _themeTile(BuildContext ctx, ThemeMode mode, String label, IconData icon, ThemeMode current) {
    final selected = mode == current;
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: selected ? const Icon(Icons.check, size: 18) : null,
      onTap: () {
        ThemeController.instance.setMode(mode);
        Navigator.pop(ctx);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = const [
      ScheduleGridScreen(),
      TestsAdminScreen(),
      EmployeesAdminScreen(),
    ];

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: (value) => setState(() => _index = value),
            labelType: NavigationRailLabelType.all,
            trailing: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: IconButton(
                tooltip: 'Настройки',
                onPressed: _openThemeSettings,
                icon: const Icon(Icons.settings_outlined),
              ),
            ),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.calendar_month_outlined),
                label: Text('График'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.menu_book_outlined),
                label: Text('Курсы'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.people_outline),
                label: Text('Сотрудники'),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: pages[_index]),
        ],
      ),
    );
  }
}

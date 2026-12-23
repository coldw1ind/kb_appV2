import 'package:flutter/material.dart';
import '../../knowledge/workspace.dart';
import '../../api/auth_state.dart';
import '../admin/schedule_grid_screen.dart';
import 'employees_admin_screen.dart';
import 'tests_admin_screen.dart';
import 'news_admin_screen.dart';
import 'menu_admin_screen.dart';
import '../../theme/theme_controller.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({super.key, required this.onExit});
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) => KnowledgeSpace(
    desktop: true,
    signOut: () {
      AuthState.clear();
      onExit();
    },
    service: (key) async {
      final page = switch (key) {
        'schedule' => const ScheduleGridScreen(),
        'courses' => const TestsAdminScreen(),
        'people' => const EmployeesAdminScreen(),
        'news' => const NewsAdminScreen(),
        'menu' => const MenuAdminScreen(),
        _ => throw ArgumentError(key),
      };
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (c) => Scaffold(
            appBar: AppBar(
              title: Text(modules[key] ?? 'Сотрудники'),
              leading: BackButton(onPressed: () => Navigator.pop(c)),
              actions: [const ThemeModeButton()],
            ),
            body: page,
          ),
        ),
      );
    },
  );
}

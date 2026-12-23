import 'theme/liquid.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'dart:math' show min, pi, sin;
import 'package:flutter/material.dart';
import 'package:flutter_application_1/screens/achievements/achievements_screen.dart';
import 'package:flutter_application_1/screens/calendar/month_or_week.dart';
import 'package:flutter_application_1/screens/learning_panel/learn_screen.dart';
import 'package:flutter_application_1/screens/team_panel/team_screen.dart';
import 'package:flutter_application_1/screens/home_panel/home_screen.dart';
import 'package:flutter_application_1/theme/app_colors.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  late final List<Widget> _screens = [
    HomeScreen(onCalendar: () => select(1)),
    const CalendarTab(),
    const LearningScreen(),
    const AchievementsScreen(),
    const TeamScreen(),
  ];

  void select(int index) {
    if (index != _currentIndex) setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: _currentIndex == 0,
      body: Rise(key: ValueKey(_currentIndex), child: _screens[_currentIndex]),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
          child: RollingNavigationBar(index: _currentIndex, onSelected: select),
        ),
      ),
    );
  }
}

class RollingNavigationBar extends StatelessWidget {
  const RollingNavigationBar({
    super.key,
    required this.index,
    required this.onSelected,
  });
  final int index;
  final ValueChanged<int> onSelected;

  static const tabs = [
    ('Главная', LucideIcons.house),
    ('Смены', LucideIcons.calendar_days),
    ('Обучение', LucideIcons.graduation_cap),
    ('Успехи', LucideIcons.trophy),
    ('Команда', LucideIcons.users_round),
  ];

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return FloatingGlass(
      radius: 34,
      child: Material(
        type: MaterialType.transparency,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final slot = bounds.maxWidth / tabs.length;
            return TweenAnimationBuilder<double>(
              tween: Tween(end: index.toDouble()),
              duration: reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 420),
              curve: const Cubic(.32, .02, .18, 1),
              builder: (context, position, _) {
                // Stretch between stops and settle at the center of the selected icon.
                final stretch = sin(pi * position).abs();
                final width = min(55.0, slot - 10) + stretch * 16;
                return Stack(
                  children: [
                    PositionedDirectional(
                      start: (position + .5) * slot - width / 2,
                      top: 8 + stretch * 1.5,
                      width: width,
                      height: 32 - stretch * 3,
                      child: const LiquidPill(
                        key: ValueKey('rolling-indicator'),
                        interactive: false,
                        child: SizedBox.expand(),
                      ),
                    ),
                    NavigationBar(
                      height: 68,
                      elevation: 0,
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      indicatorColor: Colors.transparent,
                      animationDuration: reduced
                          ? Duration.zero
                          : motion(context, 180),
                      selectedIndex: index,
                      onDestinationSelected: onSelected,
                      labelTextStyle: WidgetStateProperty.resolveWith(
                        (states) => TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: states.contains(WidgetState.selected)
                              ? context.club.accent
                              : context.club.textMuted,
                        ),
                      ),
                      destinations: List.generate(tabs.length, (i) {
                        final (label, icon) = tabs[i];
                        final amount = (1 - (position - i).abs() * 1.7).clamp(
                          0.0,
                          1.0,
                        );
                        final color = Color.lerp(
                          context.club.textMuted,
                          AppColors.background,
                          amount,
                        );
                        return NavigationDestination(
                          label: label,
                          icon: Icon(icon, size: 20, color: color),
                          selectedIcon: Icon(icon, size: 21, color: color),
                        );
                      }),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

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

  final List<Widget> _screens = [
    const HomeScreen(),
    const CalendarTab(),
    const LearningScreen(),
    const AchievementsScreen(),
    const TeamScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
          child: RollingNavigationBar(
            index: _currentIndex,
            onSelected: (index) {
              if (index != _currentIndex) setState(() => _currentIndex = index);
            },
          ),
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
    ('Главная', Icons.home_outlined, Icons.home_rounded),
    ('Смены', Icons.calendar_month_outlined, Icons.calendar_month_rounded),
    ('Обучение', Icons.school_outlined, Icons.school_rounded),
    ('Успехи', Icons.emoji_events_outlined, Icons.emoji_events_rounded),
    ('Команда', Icons.people_outline, Icons.people_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: ColoredBox(
        color: AppColors.surface,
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
                final width = min(64.0, slot - 6) + stretch * 16;
                return Stack(
                  children: [
                    PositionedDirectional(
                      start: (position + .5) * slot - width / 2,
                      top: 10 + stretch * 1.5,
                      width: width,
                      height: 32 - stretch * 3,
                      child: const DecoratedBox(
                        key: ValueKey('rolling-indicator'),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.all(Radius.circular(32)),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xffffb570),
                              AppColors.accent,
                              Color(0xffff9657),
                            ],
                          ),
                        ),
                      ),
                    ),
                    NavigationBar(
                      height: 72,
                      elevation: 0,
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      indicatorColor: Colors.transparent,
                      animationDuration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      selectedIndex: index,
                      onDestinationSelected: onSelected,
                      labelTextStyle: WidgetStateProperty.resolveWith(
                        (states) => TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: states.contains(WidgetState.selected)
                              ? AppColors.accent
                              : AppColors.textMuted,
                        ),
                      ),
                      destinations: List.generate(tabs.length, (i) {
                        final (label, outline, filled) = tabs[i];
                        final amount = (1 - (position - i).abs() * 1.7).clamp(
                          0.0,
                          1.0,
                        );
                        final color = Color.lerp(
                          AppColors.textMuted,
                          AppColors.background,
                          amount,
                        );
                        return NavigationDestination(
                          label: label,
                          icon: Icon(outline, color: color),
                          selectedIcon: Icon(filled, color: color),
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

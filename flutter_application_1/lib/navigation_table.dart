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
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: AppColors.accent,
          unselectedItemColor: AppColors.textMuted,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined, size: 22), activeIcon: Icon(Icons.home, size: 22), label: 'Главная'),
            BottomNavigationBarItem(icon: Icon(Icons.calendar_today_outlined, size: 22), activeIcon: Icon(Icons.calendar_today, size: 22), label: 'Смены'),
            BottomNavigationBarItem(icon: Icon(Icons.menu_book_outlined, size: 22), activeIcon: Icon(Icons.menu_book, size: 22), label: 'Обучение'),
            BottomNavigationBarItem(icon: Icon(Icons.task_alt_outlined, size: 22), activeIcon: Icon(Icons.task_alt, size: 22), label: 'Задачи'),
            BottomNavigationBarItem(icon: Icon(Icons.people_outline, size: 22), activeIcon: Icon(Icons.people, size: 22), label: 'Команда'),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter_application_1/widgets/club.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/screens/calendar/month_calendar_screen.dart';
import 'package:flutter_application_1/screens/calendar/week_calendar_screen.dart';
import 'package:flutter_application_1/theme/app_colors.dart';

class CalendarTab extends StatefulWidget {
  const CalendarTab({super.key});

  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  bool _isMonthView = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Смены', Icons.calendar_month_rounded),
                  // ← ИЗМЕНЕНО: отступ между «Смены» и переключателем увеличен с 12 до 20
                  const SizedBox(height: 20),
                  CalendarChange(
                    isMonthView: _isMonthView,
                    onViewChanged: (isMonth) =>
                        setState(() => _isMonthView = isMonth),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _isMonthView
                ? CalendarScreen(
                    onSwitchToWeek: () => setState(() => _isMonthView = false),
                  )
                : WeekCalendarScreen(
                    onSwitchToMonth: () => setState(() => _isMonthView = true),
                  ),
          ),
        ],
      ),
    );
  }
}

class CalendarChange extends StatelessWidget {
  final bool isMonthView;
  final ValueChanged<bool> onViewChanged;

  const CalendarChange({
    super.key,
    required this.isMonthView,
    required this.onViewChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => onViewChanged(true),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isMonthView ? AppColors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  'Месяц',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isMonthView
                        ? AppColors.background
                        : AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => onViewChanged(false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: !isMonthView ? AppColors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  'Неделя',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: !isMonthView
                        ? AppColors.background
                        : AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
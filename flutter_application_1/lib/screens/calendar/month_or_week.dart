import '../../theme/liquid.dart';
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
      backgroundColor: context.club.background,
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
            child: Rise(
              key: ValueKey(_isMonthView),
              child: _isMonthView
                  ? CalendarScreen(
                      onSwitchToWeek: () =>
                          setState(() => _isMonthView = false),
                    )
                  : WeekCalendarScreen(
                      onSwitchToMonth: () =>
                          setState(() => _isMonthView = true),
                    ),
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
      padding: const EdgeInsets.all(4),
      height: 52,
      decoration: glass(context, radius: 28),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedAlign(
            alignment: isMonthView
                ? Alignment.centerLeft
                : Alignment.centerRight,
            duration: motion(context, 320),
            curve: Curves.easeOutCubic,
            child: const FractionallySizedBox(
              widthFactor: .5,
              heightFactor: 1,
              child: LiquidPill(interactive: false, child: SizedBox.expand()),
            ),
          ),
          Row(
            children: [
              for (final month in [true, false])
                Expanded(
                  child: Semantics(
                    selected: month == isMonthView,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        foregroundColor: month == isMonthView
                            ? AppColors.background
                            : context.club.textMuted,
                      ),
                      onPressed: () => onViewChanged(month),
                      child: Text(month ? 'Месяц' : 'Неделя'),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

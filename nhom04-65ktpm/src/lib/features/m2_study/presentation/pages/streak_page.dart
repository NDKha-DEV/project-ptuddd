import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../viewmodels/study_viewmodel.dart';
import '../../domain/models/streak_info.dart';

class StreakPage extends StatelessWidget {
  const StreakPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text('Chuỗi học tập'),
        centerTitle: true,
      ),
      body: Consumer<StudyViewModel>(
        builder: (context, viewModel, child) {
          final streak = viewModel.streakInfo;
          if (streak == null) return const Center(child: CircularProgressIndicator());

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                _buildStreakStats(streak),
                const SizedBox(height: 24),
                _buildCalendarCard(context, streak),
                const SizedBox(height: 24),
                _buildLegend(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStreakStats(StreakInfo streak) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Chuỗi hiện tại',
            '${streak.currentStreak}',
            'ngày',
            Icons.local_fire_department_rounded,
            const Color(0xFFEA580C),
            const Color(0xFFFFF7ED),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Kỷ lục dài nhất',
            '${streak.longestStreak}',
            'ngày',
            Icons.emoji_events_rounded,
            const Color(0xFFF59E0B),
            const Color(0xFFFFFBEB),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, String unit, IconData icon, Color color, Color bgColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
              const SizedBox(width: 4),
              Text(unit, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildCalendarCard(BuildContext context, StreakInfo streak) {
    final studyDates = streak.studyDates.map((d) => DateTime(d.year, d.month, d.day)).toSet();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: TableCalendar(
        locale: 'vi_VN',
        firstDay: DateTime.utc(2024, 1, 1),
        lastDay: DateTime.now().add(const Duration(days: 365)),
        focusedDay: now,
        calendarFormat: CalendarFormat.month,
        availableGestures: AvailableGestures.horizontalSwipe,
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
          leftChevronIcon: Icon(Icons.chevron_left, color: Color(0xFF4F46E5)),
          rightChevronIcon: Icon(Icons.chevron_right, color: Color(0xFF4F46E5)),
        ),
        daysOfWeekStyle: const DaysOfWeekStyle(
          weekdayStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.bold),
          weekendStyle: TextStyle(color: Color(0xFFF43F5E), fontSize: 12, fontWeight: FontWeight.bold),
        ),
        calendarStyle: const CalendarStyle(
          outsideDaysVisible: false,
          todayDecoration: BoxDecoration(color: Colors.transparent),
          todayTextStyle: TextStyle(color: Color(0xFF4F46E5), fontWeight: FontWeight.bold),
        ),
        calendarBuilders: CalendarBuilders(
          defaultBuilder: (context, day, focusedDay) => _buildDayItem(day, studyDates, today),
          todayBuilder: (context, day, focusedDay) => _buildDayItem(day, studyDates, today, isToday: true),
          disabledBuilder: (context, day, focusedDay) => _buildDayItem(day, studyDates, today, isDisabled: true),
        ),
      ),
    );
  }

  Widget _buildDayItem(DateTime day, Set<DateTime> studyDates, DateTime today, {bool isToday = false, bool isDisabled = false}) {
    final normalizedDay = DateTime(day.year, day.month, day.day);
    final hasLearned = studyDates.contains(normalizedDay);
    
    return Container(
      margin: const EdgeInsets.all(4.0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: hasLearned ? const Color(0xFFEA580C) : Colors.transparent,
        shape: BoxShape.circle,
        border: isToday 
          ? Border.all(color: hasLearned ? const Color(0xFF4F46E5) : const Color(0xFF4F46E5), width: 2, style: hasLearned ? BorderStyle.solid : BorderStyle.solid) 
          : null,
      ),
      child: Text(
        '${day.day}',
        style: TextStyle(
          color: hasLearned ? Colors.white : (isToday ? const Color(0xFF4F46E5) : (day.weekday == 7 ? const Color(0xFFF43F5E) : const Color(0xFF1E293B))),
          fontWeight: (hasLearned || isToday) ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildLegend() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildLegendItem(const Color(0xFFEA580C), 'Đã hoàn thành'),
          const SizedBox(width: 20),
          _buildLegendItem(null, 'Hôm nay', showBorder: true),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color? color, String label, {bool showBorder = false}) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color ?? Colors.transparent,
            shape: BoxShape.circle,
            border: showBorder ? Border.all(color: const Color(0xFF4F46E5), width: 1.5) : null,
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
      ],
    );
  }
}

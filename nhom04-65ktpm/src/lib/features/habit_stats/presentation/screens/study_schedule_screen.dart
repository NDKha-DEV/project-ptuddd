import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../providers/habit_provider.dart';
import '../../data/models/study_session_model.dart';

class StudyScheduleScreen extends StatefulWidget {
  const StudyScheduleScreen({super.key});

  @override
  State<StudyScheduleScreen> createState() =>
      _StudyScheduleScreenState();
}

class _StudyScheduleScreenState
    extends State<StudyScheduleScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HabitProvider>().loadSessionHistory();
    });
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  String _formatDuration(int minutes) {
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (hours == 0) {
      return '$remainingMinutes phút';
    }

    if (remainingMinutes == 0) {
      return '$hours giờ';
    }

    return '$hours giờ $remainingMinutes phút';
  }

  List<StudySessionModel> _getDailySessions(
    HabitProvider provider,
  ) {
    final sessions = provider.getSessionsByDate(_selectedDate);

    return sessions
        .where((session) => session.isCompleted)
        .toList()
      ..sort(
        (a, b) => b.startedAt.compareTo(a.startedAt),
      );
  }

  int _getDailyTotal(List<StudySessionModel> sessions) {
    return sessions.fold<int>(
      0,
      (total, session) => total + session.durationMinutes,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Lịch học theo ngày',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
      ),
      body: Consumer<HabitProvider>(
        builder: (context, provider, child) {
          if (provider.isLoadingHistory &&
              provider.sessions.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final sessions = _getDailySessions(provider);
          final totalMinutes = _getDailyTotal(sessions);

          return RefreshIndicator(
            onRefresh: provider.loadSessionHistory,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                // CALENDAR
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: CalendarDatePicker(
                      initialDate: _selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      onDateChanged: (date) {
                        setState(() {
                          _selectedDate = _dateOnly(date);
                        });
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // SELECTED DATE
                Text(
                  DateFormat(
                    'EEEE, dd/MM/yyyy',
                    'vi',
                  ).format(_selectedDate),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 10),

                // DAILY SUMMARY
                Container(
                  decoration: BoxDecoration(
                    gradient: AppTheme.heroGradient(context),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.menu_book_rounded,
                          size: 26,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tổng thời gian học',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _formatDuration(totalMinutes),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${sessions.length} phiên học hoàn thành',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // SESSION LIST TITLE
                Text(
                  'Chi tiết phiên học',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 10),

                if (sessions.isEmpty)
                  _buildEmptyState()
                else
                  ...sessions.map(_buildSessionCard),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 32,
          horizontal: 20,
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.event_busy_rounded,
                size: 28,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Chưa có phiên học',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Ngày này chưa có phiên học hoàn thành.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCard(StudySessionModel session) {
    final scheme = Theme.of(context).colorScheme;
    final success = AppTheme.successColor(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.school_rounded, color: scheme.primary),
        ),
        title: Text(
          session.habitName.isNotEmpty
              ? session.habitName
              : 'Phiên học tập trung',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bắt đầu: ${DateFormat('HH:mm').format(session.startedAt)}',
              ),
              const SizedBox(height: 3),
              Text(
                'Thời lượng: ${_formatDuration(session.durationMinutes)}',
              ),
            ],
          ),
        ),
        trailing: Icon(
          Icons.check_circle_rounded,
          color: success,
        ),
      ),
    );
  }
}

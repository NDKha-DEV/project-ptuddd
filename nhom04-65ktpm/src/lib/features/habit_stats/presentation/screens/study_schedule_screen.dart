
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Lịch học theo ngày',
          style: TextStyle(fontWeight: FontWeight.bold),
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
              padding: const EdgeInsets.all(16),
              children: [
                // CALENDAR
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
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

                const SizedBox(height: 20),

                // SELECTED DATE
                Text(
                  DateFormat(
                    'EEEE, dd/MM/yyyy',
                    'vi',
                  ).format(_selectedDate),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                // DAILY SUMMARY
                Card(
                  color: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Icon(
                          Icons.menu_book_rounded,
                          size: 36,
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tổng thời gian học',
                                style: TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                _formatDuration(totalMinutes),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${sessions.length} phiên học hoàn thành',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // SESSION LIST TITLE
                const Text(
                  'Chi tiết phiên học',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                if (sessions.isEmpty)
                  _buildEmptyState()
                else
                  ...sessions.map(_buildSessionCard),

                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Card(
      elevation: 0,
      color: Theme.of(context)
          .colorScheme
          .surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(
          vertical: 32,
          horizontal: 20,
        ),
        child: Column(
          children: [
            Icon(
              Icons.event_busy_rounded,
              size: 52,
              color: Colors.grey,
            ),
            SizedBox(height: 12),
            Text(
              'Chưa có phiên học',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Ngày này chưa có phiên học hoàn thành.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCard(StudySessionModel session) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          backgroundColor:
              Theme.of(context).colorScheme.primaryContainer,
          child: const Icon(Icons.school_rounded),
        ),
        title: Text(
          session.habitName.isNotEmpty
              ? session.habitName
              : 'Phiên học tập trung',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bắt đầu: ${DateFormat('HH:mm').format(session.startedAt)}',
              ),
              const SizedBox(height: 4),
              Text(
                'Thời lượng: ${_formatDuration(session.durationMinutes)}',
              ),
            ],
          ),
        ),
        trailing: const Icon(
          Icons.check_circle,
          color: Colors.green,
        ),
      ),
    );
  }
}

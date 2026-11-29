import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../viewmodels/study_viewmodel.dart';
import '../../domain/models/study_session.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text('Lịch sử học tập'),
        centerTitle: true,
      ),
      body: Consumer<StudyViewModel>(
        builder: (context, viewModel, child) {
          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (viewModel.sessions.isEmpty) {
            return _buildEmptyState();
          }

          // Group sessions by day
          final Map<String, List<StudySession>> grouped = {};
          final dateFormat = DateFormat('dd/MM/yyyy');
          final today = dateFormat.format(DateTime.now());
          final yesterday = dateFormat.format(DateTime.now().subtract(const Duration(days: 1)));
          
          final sortedSessions = viewModel.sessions.toList()
            ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

          for (var session in sortedSessions) {
            final key = dateFormat.format(session.completedAt);
            grouped.putIfAbsent(key, () => []).add(session);
          }

          final sortedKeys = grouped.keys.toList();

          return Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                itemCount: sortedKeys.length,
                itemBuilder: (context, index) {
                  final date = sortedKeys[index];
                  final daySessions = grouped[date]!;
                  
                  String displayDate = date;
                  if (date == today) {
                    displayDate = 'Hôm nay';
                  } else if (date == yesterday) {
                    displayDate = 'Hôm qua';
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 12, left: 4),
                        child: Text(
                          displayDate,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                      ...daySessions.map((s) => _buildSessionItem(context, s)),
                      const SizedBox(height: 8),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSessionItem(BuildContext context, StudySession session) {
    final timeFormat = DateFormat('HH:mm');
    final color = session.score >= 8.0 
        ? const Color(0xFF4F46E5) 
        : (session.score >= 5.0 ? const Color(0xFFF59E0B) : const Color(0xFFE11D48));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                session.score.toStringAsFixed(1),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.lessonName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 14, color: Color(0xFF94A3B8)),
                    const SizedBox(width: 4),
                    Text(
                      '${session.durationMinutes} phút',
                      style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.schedule, size: 14, color: Color(0xFF94A3B8)),
                    const SizedBox(width: 4),
                    Text(
                      timeFormat.format(session.completedAt),
                      style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1), size: 20),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.history_edu_rounded, size: 64, color: Color(0xFFCBD5E1)),
          ),
          const SizedBox(height: 24),
          const Text(
            'Chưa có lịch sử học tập',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 8),
          const Text(
            'Các buổi học của bạn sẽ xuất hiện tại đây',
            style: TextStyle(color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }
}

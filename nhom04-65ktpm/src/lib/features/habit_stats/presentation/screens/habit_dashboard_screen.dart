
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/habit_provider.dart';

class HabitDashboardScreen extends StatefulWidget {
  const HabitDashboardScreen({super.key});

  @override
  State<HabitDashboardScreen> createState() =>
      _HabitDashboardScreenState();
}

class _HabitDashboardScreenState
    extends State<HabitDashboardScreen> {
  int _dailyGoal = 30;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<HabitProvider>(
      builder: (context, provider, child) {
        final studiedMinutes = provider.studiedMinutesToday;

        final progress =
            (studiedMinutes / _dailyGoal).clamp(0.0, 1.0);

        final isBusy = provider.isSavingSession;

        final canChangeDuration =
            !provider.isRunning &&
            !isBusy &&
            provider.remainingSeconds ==
                provider.selectedMinutes * 60;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Daily You',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.calendar_month_outlined),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Lịch học sẽ được bổ sung sau.'),
                    ),
                  );
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Xin chào! 👋',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Hãy duy trì thói quen học tiếng Anh B1 mỗi ngày.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),

              _sectionTitle('Mục tiêu hôm nay'),
              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Thời gian mục tiêu',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '$_dailyGoal phút',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(
                            value: 30,
                            label: Text('30 phút'),
                          ),
                          ButtonSegment(
                            value: 45,
                            label: Text('45 phút'),
                          ),
                          ButtonSegment(
                            value: 60,
                            label: Text('60 phút'),
                          ),
                        ],
                        selected: {_dailyGoal},
                        onSelectionChanged: (values) {
                          setState(() {
                            _dailyGoal = values.first;
                          });
                        },
                      ),

                      const SizedBox(height: 24),

                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Tiến độ học tập'),
                          Text(
                            '$studiedMinutes/$_dailyGoal phút',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 12,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        '${(progress * 100).round()}% hoàn thành mục tiêu',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              _sectionTitle('Thói quen học tập'),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      context,
                      icon: Icons.local_fire_department,
                      title: 'Streak hiện tại',
                      value: '${provider.currentStreak} ngày',
                      color: Colors.orange,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      context,
                      icon: Icons.emoji_events_outlined,
                      title: 'Kỷ lục',
                      value: '${provider.bestStreak} ngày',
                      color: Colors.amber.shade800,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // WEEKLY STUDY CHART - COMMIT 12

              _sectionTitle('Thống kê học tập 7 ngày'),
              const SizedBox(height: 12),

              _weeklyChart(context, provider),

              const SizedBox(height: 24),

              _sectionTitle('Phiên học tập'),
              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 48,
                        color: theme.colorScheme.primary,
                      ),

                      const SizedBox(height: 12),

                      Text(
                        provider.formattedTime,
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 16),

                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(
                            value: 30,
                            label: Text('30 phút'),
                          ),
                          ButtonSegment(
                            value: 45,
                            label: Text('45 phút'),
                          ),
                          ButtonSegment(
                            value: 60,
                            label: Text('60 phút'),
                          ),
                        ],
                        selected: {provider.selectedMinutes},
                        onSelectionChanged: canChangeDuration
                            ? (values) {
                                provider.selectDuration(values.first);
                              }
                            : null,
                      ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: isBusy
                                  ? null
                                  : provider.isRunning
                                      ? provider.pauseTimer
                                      : provider.remainingSeconds <
                                              provider.selectedMinutes * 60
                                          ? provider.resumeTimer
                                          : provider.startTimer,
                              icon: Icon(
                                provider.isRunning
                                    ? Icons.pause
                                    : Icons.play_arrow,
                              ),
                              label: Text(
                                isBusy
                                    ? 'Đang lưu...'
                                    : provider.isRunning
                                        ? 'Tạm dừng'
                                        : provider.remainingSeconds <
                                                provider.selectedMinutes * 60
                                            ? 'Tiếp tục học'
                                            : 'Bắt đầu học',
                              ),
                            ),
                          ),

                          const SizedBox(width: 12),

                          IconButton.outlined(
                            onPressed: isBusy
                                ? null
                                : provider.resetTimer,
                            icon: const Icon(Icons.refresh),
                            tooltip: 'Đặt lại',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              _sectionTitle('Nhật ký học tập'),
              const SizedBox(height: 12),

              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.edit_note,
                    color: theme.colorScheme.primary,
                    size: 32,
                  ),
                  title: const Text('Ghi lại buổi học hôm nay'),
                  subtitle: const Text(
                    'Lưu từ vựng mới và nội dung bạn đã học.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Daily Log sẽ được triển khai sau.',
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),

              Center(
                child: Text(
                  'TLU B1 Daily • '
                  '${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  // WEEKLY CHART

  Widget _weeklyChart(
    BuildContext context,
    HabitProvider provider,
  ) {
    final theme = Theme.of(context);

    final data = provider.studiedMinutesByDay;
    final entries = data.entries.toList();

    int maxMinutes = 0;

    for (final entry in entries) {
      if (entry.value > maxMinutes) {
        maxMinutes = entry.value;
      }
    }

    final today = DateTime.now();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Thời gian học mỗi ngày',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${provider.studiedMinutesThisWeek} phút tuần này',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            if (entries.isEmpty)
              const SizedBox(
                height: 140,
                child: Center(
                  child: Text('Chưa có dữ liệu học tập.'),
                ),
              )
            else
              SizedBox(
                height: 155,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: entries.map((entry) {
                    final date = entry.key;
                    final minutes = entry.value;

                    final isToday =
                        date.year == today.year &&
                        date.month == today.month &&
                        date.day == today.day;

                    final barHeight = maxMinutes == 0
                        ? 4.0
                        : (minutes / maxMinutes * 100)
                            .clamp(4.0, 100.0);

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '$minutes',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: isToday
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ),

                            const SizedBox(height: 6),

                            Container(
                              height: barHeight,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: isToday
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.secondaryContainer,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(8),
                                ),
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              DateFormat('dd/MM').format(date),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isToday
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight: isToday
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

            const SizedBox(height: 12),

            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Hôm nay',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(width: 16),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Các ngày khác',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _statCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/habit_provider.dart';
import 'study_schedule_screen.dart';

class HabitDashboardScreen extends StatefulWidget {
  const HabitDashboardScreen({super.key});

  @override
  State<HabitDashboardScreen> createState() =>
      _HabitDashboardScreenState();
}

class _HabitDashboardScreenState
    extends State<HabitDashboardScreen> {

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final provider = context.read<HabitProvider>();

      provider.loadSessionHistory();
      provider.loadStatistics();
      provider.loadDailyStudyGoal();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<HabitProvider>(
      builder: (context, provider, child) {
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
                icon: const Icon(Icons.history),
                tooltip: 'Lịch sử phiên học',
                onPressed: () {
                  provider.loadSessionHistory();

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Đã làm mới lịch sử phiên học.',
                      ),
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

              _dailyGoalCard(context, provider),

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
                                provider.selectDuration(
                                  values.first,
                                );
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

              _sectionTitle('Lịch sử phiên học'),
              const SizedBox(height: 12),

              _sessionHistorySection(context, provider),

              const SizedBox(height: 12),

              _sectionTitle('Lịch học theo ngày'),
              const SizedBox(height: 12),

              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    radius: 25,
                    backgroundColor:
                        theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.calendar_month_rounded,
                      size: 28,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  title: const Text(
                    'Xem lịch học',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'Xem phiên học, thời gian và tổng thời lượng '
                      'theo từng ngày.',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const StudyScheduleScreen(),
                      ),
                    );
                  },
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

  // ==================== DAILY GOAL ====================

  Widget _dailyGoalCard(
    BuildContext context,
    HabitProvider provider,
  ) {
    final theme = Theme.of(context);

    final goal = provider.dailyGoalMinutes;
    final studied = provider.studiedMinutesToday;
    final progress = provider.dailyGoalProgress;

    const presets = [30, 45, 60];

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
                  'Thời gian mục tiêu',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$goal phút',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...presets.map((minutes) {
                  return ChoiceChip(
                    label: Text('$minutes phút'),
                    selected: goal == minutes,
                    onSelected: (_) {
                      provider.setDailyStudyGoal(minutes);
                    },
                  );
                }),

                ActionChip(
                  avatar: const Icon(Icons.edit, size: 18),
                  label: const Text('Tùy chỉnh'),
                  onPressed: () {
                    _showCustomGoalDialog(context, provider);
                  },
                ),
              ],
            ),

            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Tiến độ học tập'),
                Text(
                  '$studied/$goal phút',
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

            const SizedBox(height: 8),

            Text(
              provider.isDailyGoalCompleted
                  ? 'Chúc mừng! Bạn đã hoàn thành mục tiêu hôm nay 🎉'
                  : 'Còn ${provider.remainingGoalMinutes} phút nữa để đạt mục tiêu.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: provider.isDailyGoalCompleted
                    ? Colors.green
                    : theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== CUSTOM GOAL DIALOG ====================

  Future<void> _showCustomGoalDialog(
    BuildContext context,
    HabitProvider provider,
  ) async {
    final controller = TextEditingController(
      text: provider.dailyGoalMinutes.toString(),
    );

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tùy chỉnh mục tiêu'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Thời gian học',
                suffixText: 'phút/ngày',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final minutes = int.tryParse(value ?? '');

                if (minutes == null ||
                    minutes < 1 ||
                    minutes > 1440) {
                  return 'Nhập từ 1 đến 1440 phút';
                }

                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(
                    dialogContext,
                    int.parse(controller.text.trim()),
                  );
                }
              },
              child: const Text('Lưu'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result != null && mounted) {
      await provider.setDailyStudyGoal(result);

      if (!mounted || !context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã cập nhật mục tiêu: $result phút/ngày.',
          ),
      ),
    );
  }
}

  Widget _sessionHistorySection(
    BuildContext context,
    HabitProvider provider,
  ) {
    final theme = Theme.of(context);

    final sessions = provider.sessions;

    final totalMinutes = provider.totalStudyMinutes;
    final completedCount = provider.totalCompletedSessions;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _historyStatCard(
                context,
                icon: Icons.menu_book_outlined,
                title: 'Phiên hoàn thành',
                value: '$completedCount',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _historyStatCard(
                context,
                icon: Icons.access_time,
                title: 'Tổng thời gian',
                value: _formatTotalMinutes(totalMinutes),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Card(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Các phiên học gần đây',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: provider.isLoadingHistory
                          ? null
                          : provider.loadSessionHistory,
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Làm mới',
                    ),
                  ],
                ),
              ),

              if (provider.isLoadingHistory && sessions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                )
              else if (sessions.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.history,
                        size: 52,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Chưa có lịch sử phiên học',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Hoàn thành một phiên học để lưu lại lịch sử.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                )
              else
                ...sessions.map((session) {
                  final dateText = DateFormat(
                    'dd/MM/yyyy • HH:mm',
                  ).format(session.startedAt);

                  return Column(
                    children: [
                      const Divider(height: 1),

                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: session.isCompleted
                              ? Colors.green.withValues(alpha: 0.12)
                              : theme.colorScheme.surfaceContainerHighest,
                          child: Icon(
                            session.isCompleted
                                ? Icons.check_circle_outline
                                : Icons.timer_outlined,
                            color: session.isCompleted
                                ? Colors.green
                                : theme.colorScheme.primary,
                          ),
                        ),
                        title: Text(
                          session.habitName.isNotEmpty
                              ? session.habitName
                              : 'Phiên học tập',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(dateText),
                              const SizedBox(height: 4),
                              Text(
                                session.isCompleted
                                    ? 'Đã hoàn thành • ${session.durationMinutes} phút'
                                    : 'Chưa hoàn thành • ${session.durationMinutes} phút',
                                style: TextStyle(
                                  color: session.isCompleted
                                      ? Colors.green
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          tooltip: 'Xóa phiên học',
                          onPressed: () {
                            _confirmDeleteSession(
                              context,
                              provider,
                              session.id,
                            );
                          },
                        ),
                      ),
                    ],
                  );
                }),

              if (sessions.isNotEmpty)
                const Divider(height: 1),

              if (sessions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: () {
                        _confirmClearHistory(context, provider);
                      },
                      icon: const Icon(
                        Icons.delete_sweep_outlined,
                      ),
                      label: const Text('Xóa toàn bộ lịch sử'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _historyStatCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(
              icon,
              color: theme.colorScheme.primary,
              size: 28,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  String _formatTotalMinutes(int minutes) {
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

  Future<void> _confirmDeleteSession(
    BuildContext context,
    HabitProvider provider,
    String sessionId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Xóa phiên học?'),
          content: const Text(
            'Bạn có chắc chắn muốn xóa phiên học này không?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await provider.deleteStudySession(sessionId);
    }
  }

  Future<void> _confirmClearHistory(
    BuildContext context,
    HabitProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Xóa toàn bộ lịch sử?'),
          content: const Text(
            'Toàn bộ lịch sử phiên học sẽ bị xóa. '
            'Bạn không thể khôi phục dữ liệu sau thao tác này.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Xóa tất cả'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await provider.clearStudyHistory();
    }
  }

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

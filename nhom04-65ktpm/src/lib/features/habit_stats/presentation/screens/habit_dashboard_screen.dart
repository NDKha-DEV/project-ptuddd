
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

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã cập nhật mục tiêu: $result phút/ngày.',
          ),
        ),
      );
    }
  }

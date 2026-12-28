import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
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
    final scheme = theme.colorScheme;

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
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.history_rounded),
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              _greetingBanner(context),

              const SizedBox(height: 18),

              _sectionTitle(context, 'Mục tiêu hôm nay'),
              const SizedBox(height: 10),

              _dailyGoalCard(context, provider),

              const SizedBox(height: 20),

              _sectionTitle(context, 'Thói quen học tập'),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      context,
                      icon: Icons.local_fire_department_rounded,
                      title: 'Streak hiện tại',
                      value: '${provider.currentStreak} ngày',
                      color: AppTheme.orangeAccent(context),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: _statCard(
                      context,
                      icon: Icons.emoji_events_rounded,
                      title: 'Kỷ lục',
                      value: '${provider.bestStreak} ngày',
                      color: AppTheme.warningColor(context),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              _sectionTitle(context, 'Thống kê học tập 7 ngày'),
              const SizedBox(height: 10),

              _weeklyChart(context, provider),

              const SizedBox(height: 20),

              _sectionTitle(context, 'Phiên học tập'),
              const SizedBox(height: 10),

              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          provider.isRunning
                              ? Icons.hourglass_top_rounded
                              : Icons.timer_outlined,
                          size: 30,
                          color: scheme.primary,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        provider.formattedTime,
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),

                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<int>(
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
                          showSelectedIcon: false,
                          onSelectionChanged: canChangeDuration
                              ? (values) {
                                  provider.selectDuration(
                                    values.first,
                                  );
                                }
                              : null,
                        ),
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
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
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

                          const SizedBox(width: 10),

                          IconButton.outlined(
                            onPressed: isBusy
                                ? null
                                : provider.resetTimer,
                            icon: const Icon(Icons.refresh_rounded),
                            tooltip: 'Đặt lại',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              _sectionTitle(context, 'Lịch sử phiên học'),
              const SizedBox(height: 10),

              _sessionHistorySection(context, provider),

              const SizedBox(height: 20),

              _sectionTitle(context, 'Lịch học theo ngày'),
              const SizedBox(height: 10),

              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  leading: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.calendar_month_rounded,
                      size: 24,
                      color: scheme.primary,
                    ),
                  ),
                  title: const Text(
                    'Xem lịch học',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Xem phiên học, thời gian và tổng thời lượng '
                      'theo từng ngày.',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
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

              const SizedBox(height: 20),

              _sectionTitle(context, 'Nhật ký học tập'),
              const SizedBox(height: 10),

              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  leading: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppTheme.infoColor(context).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.edit_note_rounded,
                      color: AppTheme.infoColor(context),
                      size: 26,
                    ),
                  ),
                  title: const Text(
                    'Ghi lại buổi học hôm nay',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Lưu từ vựng mới và nội dung bạn đã học.',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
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

              const SizedBox(height: 20),

              Center(
                child: Text(
                  'TLU B1 Daily • '
                  '${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _greetingBanner(BuildContext context) {
    final theme = Theme.of(context);
    final todayLabel = DateFormat('dd/MM/yyyy').format(DateTime.now());

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Hôm nay · $todayLabel',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      'Xin chào!',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.waving_hand_rounded,
                      color: Color(0xFFFDE68A),
                      size: 22,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Hãy duy trì thói quen học tiếng Anh B1 mỗi ngày.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.auto_stories_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== DAILY GOAL ====================

  Widget _dailyGoalCard(
    BuildContext context,
    HabitProvider provider,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final success = AppTheme.successColor(context);

    final goal = provider.dailyGoalMinutes;
    final studied = provider.studiedMinutesToday;
    final progress = provider.dailyGoalProgress;

    const presets = [30, 45, 60];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Thời gian mục tiêu',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$goal phút/ngày',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                ActionChip(
                  avatar: Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: scheme.primary,
                  ),
                  label: const Text('Tùy chỉnh'),
                  onPressed: () {
                    _showCustomGoalDialog(context, provider);
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                for (final minutes in presets) ...[
                  Expanded(
                    child: ChoiceChip(
                      label: Center(child: Text('$minutes phút')),
                      showCheckmark: false,
                      selected: goal == minutes,
                      onSelected: (_) {
                        provider.setDailyStudyGoal(minutes);
                      },
                    ),
                  ),
                  if (minutes != presets.last) const SizedBox(width: 8),
                ],
              ],
            ),

            const SizedBox(height: 18),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tiến độ học tập',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$studied/$goal phút',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: provider.isDailyGoalCompleted
                        ? success
                        : scheme.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 11,
                color: provider.isDailyGoalCompleted ? success : scheme.primary,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Icon(
                  provider.isDailyGoalCompleted
                      ? Icons.celebration_rounded
                      : Icons.track_changes_rounded,
                  size: 16,
                  color: provider.isDailyGoalCompleted
                      ? success
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    provider.isDailyGoalCompleted
                        ? 'Chúc mừng! Bạn đã hoàn thành mục tiêu hôm nay (${(progress * 100).round()}%)'
                        : '${(progress * 100).round()}% hoàn thành · Còn ${provider.remainingGoalMinutes} phút nữa để đạt mục tiêu.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: provider.isDailyGoalCompleted
                          ? success
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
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

      ScaffoldMessenger.of(this.context).showSnackBar(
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
    final scheme = theme.colorScheme;
    final success = AppTheme.successColor(context);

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
                icon: Icons.menu_book_rounded,
                title: 'Phiên hoàn thành',
                value: '$completedCount',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _historyStatCard(
                context,
                icon: Icons.access_time_rounded,
                title: 'Tổng thời gian',
                value: _formatTotalMinutes(totalMinutes),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Các phiên học gần đây',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      onPressed: provider.isLoadingHistory
                          ? null
                          : provider.loadSessionHistory,
                      icon: const Icon(Icons.refresh_rounded),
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
                        Icons.history_rounded,
                        size: 46,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Chưa có lịch sử phiên học',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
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
                          horizontal: 14,
                          vertical: 6,
                        ),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: session.isCompleted
                                ? success.withValues(alpha: 0.14)
                                : scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            session.isCompleted
                                ? Icons.check_circle_outline_rounded
                                : Icons.timer_outlined,
                            color: session.isCompleted
                                ? success
                                : scheme.primary,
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
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(dateText),
                              const SizedBox(height: 3),
                              Text(
                                session.isCompleted
                                    ? 'Đã hoàn thành • ${session.durationMinutes} phút'
                                    : 'Chưa hoàn thành • ${session.durationMinutes} phút',
                                style: TextStyle(
                                  color: session.isCompleted
                                      ? success
                                      : scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: scheme.error,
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

              if (sessions.isNotEmpty) const Divider(height: 1),

              if (sessions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(10),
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
                        foregroundColor: scheme.error,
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
    final scheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                color: scheme.primary,
                size: 22,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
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
    final scheme = Theme.of(context).colorScheme;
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
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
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
    final scheme = Theme.of(context).colorScheme;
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
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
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
    final scheme = theme.colorScheme;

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
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Thời gian học mỗi ngày',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${provider.studiedMinutesThisWeek} phút tuần này',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            if (entries.isEmpty)
              const SizedBox(
                height: 140,
                child: Center(
                  child: Text('Chưa có dữ liệu học tập.'),
                ),
              )
            else
              SizedBox(
                height: 158,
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
                        ? 6.0
                        : (minutes / maxMinutes * 100)
                            .clamp(6.0, 100.0);

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '$minutes',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isToday
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),

                            const SizedBox(height: 6),

                            Container(
                              height: barHeight,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: isToday
                                    ? scheme.primary
                                    : scheme.primaryContainer,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(8),
                                  bottom: Radius.circular(3),
                                ),
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              DateFormat('dd/MM').format(date),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isToday
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                                fontWeight: isToday
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

            const SizedBox(height: 14),

            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: scheme.primary,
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
                    color: scheme.primaryContainer,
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

  Widget _sectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w800,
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
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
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
}

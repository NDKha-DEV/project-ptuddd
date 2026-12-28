import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/daily_task_model.dart';
import '../../data/models/learning_path_model.dart';
import '../../domain/services/learning_path_generator.dart';
import '../providers/learning_path_provider.dart';
import '../widgets/day_task_card.dart';
import '../widgets/skill_summary_card.dart';
import '../widgets/week_selector.dart';
import 'english_tours_screen.dart';
import 'onboarding_survey_screen.dart';

/// M4 - Màn hình chính Tab Lộ trình học tập B1.
class LearningPathScreen extends StatefulWidget {
  const LearningPathScreen({
    super.key,
    this.onOpenTask,
    this.onOpenSurvey,
    this.onOpenTours,
  });

  final ValueChanged<DailyTask>? onOpenTask;
  final VoidCallback? onOpenSurvey;
  final VoidCallback? onOpenTours;

  @override
  State<LearningPathScreen> createState() => _LearningPathScreenState();
}

class _LearningPathScreenState extends State<LearningPathScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<LearningPathProvider>();
      if (!provider.hasActivePlan &&
          provider.tours.isEmpty &&
          !provider.isLoading) {
        provider.loadInitialData();
      }
    });
  }

  void _handleOpenTask(BuildContext context, DailyTask task) {
    if (widget.onOpenTask != null) {
      widget.onOpenTask!(task);
      return;
    }
    final route = task.targetModule == TargetModule.m2
        ? AppRoutes.materialDetail(task.targetResourceId)
        : AppRoutes.exerciseDetail(task.targetResourceId);
    context.push(route);
  }

  void _handleOpenSurvey(BuildContext context) {
    if (widget.onOpenSurvey != null) {
      widget.onOpenSurvey!();
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.push(AppRoutes.learningPathSurvey);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => const OnboardingSurveyScreen(),
      ),
    );
  }

  void _handleOpenTours(BuildContext context) {
    if (widget.onOpenTours != null) {
      widget.onOpenTours!();
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.push(AppRoutes.learningPathTours);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const EnglishToursScreen(),
      ),
    );
  }

  void _showSkillSummarySheet(BuildContext context, LearningPath plan) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: SingleChildScrollView(
            child: SkillSummaryCard(
              currentScores: plan.currentScores,
              initialScores: plan.initialScores,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showRescheduleSheet(
    BuildContext context,
    LearningPathProvider provider,
    LearningPath plan,
  ) async {
    var selectedMinutes = plan.dailyMinutes;
    var selectedExamDate =
        DateTime.tryParse(plan.examDate) ??
        DateTime.now().add(const Duration(days: 56));
    final today = DateTime.now();
    final minDate = DateTime(today.year, today.month, today.day);
    if (selectedExamDate.isBefore(minDate)) {
      selectedExamDate = minDate.add(const Duration(days: 7));
    }

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final theme = Theme.of(context);
            final scheme = theme.colorScheme;
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            size: 20,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Điều chỉnh lịch ôn tập',
                                style: theme.textTheme.titleMedium,
                              ),
                              Text(
                                'Chỉ cập nhật các ngày chưa hoàn thành, giữ nguyên lịch sử đã học.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Quỹ thời gian mỗi ngày',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final m in AppConstants.dailyMinuteOptions) ...[
                          Expanded(
                            child: ChoiceChip(
                              label: Center(child: Text('$m phút')),
                              showCheckmark: false,
                              selected: selectedMinutes == m,
                              onSelected: (_) =>
                                  setModalState(() => selectedMinutes = m),
                            ),
                          ),
                          if (m != AppConstants.dailyMinuteOptions.last)
                            const SizedBox(width: 8),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.event_rounded,
                            size: 20,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Ngày thi: ${LearningPathGenerator.formatDate(selectedExamDate)}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: selectedExamDate,
                                firstDate: minDate,
                                lastDate: minDate.add(
                                  const Duration(days: 365),
                                ),
                              );
                              if (picked != null) {
                                setModalState(() => selectedExamDate = picked);
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                            ),
                            icon: const Icon(
                              Icons.calendar_month_outlined,
                              size: 18,
                            ),
                            label: const Text('Đổi ngày'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.of(sheetContext).pop(true),
                        child: const Text('Cập nhật lộ trình'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (confirmed == true && mounted) {
      await provider.rescheduleSettings(
        dailyMinutes: selectedMinutes,
        examDate: selectedExamDate,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LearningPathProvider>();
    final plan = provider.activePlan;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lộ trình học tập'),
        actions: [
          if (plan != null) ...[
            IconButton(
              tooltip: 'Điều chỉnh lịch học',
              onPressed: provider.isSaving
                  ? null
                  : () => _showRescheduleSheet(context, provider, plan),
              icon: const Icon(Icons.tune_rounded),
            ),
            IconButton(
              tooltip: 'Khảo sát lại',
              onPressed: provider.isSaving
                  ? null
                  : () => _handleOpenSurvey(context),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ],
      ),
      body: _buildBody(context, provider, plan),
    );
  }

  Widget _buildBody(
    BuildContext context,
    LearningPathProvider provider,
    LearningPath? plan,
  ) {
    if (provider.isLoading && plan == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Đang tải lộ trình học tập...'),
          ],
        ),
      );
    }

    if (plan == null) {
      return _EmptyLearningPathView(
        toursCount: provider.tours.length,
        onStartSurvey: () => _handleOpenSurvey(context),
        onOpenTours: () => _handleOpenTours(context),
      );
    }

    final selectedWeek = provider.selectedWeek;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        if (provider.errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: scheme.onErrorContainer),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    provider.errorMessage!,
                    style: TextStyle(color: scheme.onErrorContainer),
                  ),
                ),
                TextButton(
                  onPressed: provider.clearError,
                  child: const Text('Đóng'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        _OverviewHeaderCard(
          plan: plan,
          daysUntilExam: provider.daysUntilExam,
          onShowSkills: () => _showSkillSummarySheet(context, plan),
          onRetakeSurvey: () => _handleOpenSurvey(context),
        ),
        const SizedBox(height: 12),
        _ToursBannerCard(
          totalTours: provider.tours.length,
          savedCount: provider.savedTourIds.length,
          onTap: () => _handleOpenTours(context),
        ),
        const SizedBox(height: 18),
        WeekSelector(
          weeks: plan.weeks,
          selectedWeekNumber: provider.selectedWeekNumber,
          currentWeekNumber: plan.currentWeek,
          onWeekSelected: provider.selectWeek,
        ),
        if (selectedWeek != null) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  selectedWeek.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _PhaseBadge(phase: selectedWeek.phase),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < selectedWeek.days.length; i++) ...[
            DayTaskCard(
              key: ValueKey(
                'week_${selectedWeek.weekNumber}_day_${selectedWeek.days[i].dayIndex}',
              ),
              day: selectedWeek.days[i],
              isToday: selectedWeek.days[i].date == provider.todayDateKey,
              initiallyExpanded:
                  selectedWeek.days[i].date == provider.todayDateKey ||
                  (i == 0 &&
                      selectedWeek.days.every(
                        (d) => d.date != provider.todayDateKey,
                      )),
              onToggleTask: (task) =>
                  provider.toggleTaskCompletion(task.taskId),
              onOpenTask: (task) => _handleOpenTask(context, task),
            ),
            if (i < selectedWeek.days.length - 1) const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _PhaseBadge extends StatelessWidget {
  const _PhaseBadge({required this.phase});

  final LearningPhase phase;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (phase) {
      LearningPhase.foundation => scheme.primary,
      LearningPhase.focus => AppTheme.warningColor(context),
      LearningPhase.review => AppTheme.successColor(context),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        phase.labelVi,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyLearningPathView extends StatelessWidget {
  const _EmptyLearningPathView({
    required this.toursCount,
    required this.onStartSurvey,
    required this.onOpenTours,
  });

  final int toursCount;
  final VoidCallback onStartSurvey;
  final VoidCallback onOpenTours;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                decoration: BoxDecoration(
                  gradient: AppTheme.heroGradient(context),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                      child: const Icon(
                        Icons.route_rounded,
                        size: 36,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Chưa có lộ trình B1 cá nhân',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Thực hiện khảo sát nhanh để hệ thống phân bổ lộ trình theo tuần và từng ngày vừa khít quỹ thời gian 30–60 phút/ngày.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _BenefitRow(
                      icon: Icons.event_available_rounded,
                      color: scheme.primary,
                      text: 'Tự động chia 3 chặng theo ngày thi B1 dự kiến',
                    ),
                    const SizedBox(height: 10),
                    _BenefitRow(
                      icon: Icons.bar_chart_rounded,
                      color: AppTheme.infoColor(context),
                      text: 'Ưu tiên củng cố các kỹ năng còn yếu trước',
                    ),
                    const SizedBox(height: 10),
                    _BenefitRow(
                      icon: Icons.timer_outlined,
                      color: AppTheme.warningColor(context),
                      text: 'Gói gọn nhiệm vụ 30, 45 hoặc 60 phút mỗi ngày',
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onStartSurvey,
                        icon: const Icon(Icons.assignment_outlined),
                        label: const Text('Bắt đầu khảo sát tạo lộ trình'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _ToursBannerCard(
          totalTours: toursCount,
          savedCount: 0,
          onTap: onOpenTours,
        ),
      ],
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _OverviewHeaderCard extends StatelessWidget {
  const _OverviewHeaderCard({
    required this.plan,
    required this.daysUntilExam,
    required this.onShowSkills,
    required this.onRetakeSurvey,
  });

  final LearningPath plan;
  final int? daysUntilExam;
  final VoidCallback onShowSkills;
  final VoidCallback onRetakeSurvey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percent = (plan.completionRate * 100).round();

    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient(context),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.flag_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      daysUntilExam != null
                          ? 'Còn $daysUntilExam ngày tới kỳ thi B1'
                          : 'Mục tiêu thi: ${plan.examDate}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Tuần ${plan.currentWeek}/${plan.totalWeeks}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${plan.dailyMinutes} phút/ngày · Thi ${plan.examDate}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tiến độ tổng thể: $percent%',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: plan.completionRate.clamp(0.0, 1.0),
              minHeight: 8,
              color: const Color(0xFF5EEAD4),
              backgroundColor: Colors.white.withValues(alpha: 0.22),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  onPressed: onShowSkills,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF124D96),
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.bar_chart_rounded, size: 18),
                  label: const Text(
                    'Phân tích 4 kỹ năng',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: onRetakeSurvey,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.edit_calendar_outlined, size: 17),
                  label: const Text(
                    'Khảo sát lại',
                    overflow: TextOverflow.ellipsis,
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

class _ToursBannerCard extends StatelessWidget {
  const _ToursBannerCard({
    required this.totalTours,
    required this.savedCount,
    required this.onTap,
  });

  final int totalTours;
  final int savedCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final teal = AppTheme.infoColor(context);

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: teal.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.directions_walk_rounded,
                  color: teal,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Thực hành giao tiếp thực tế – Tour dẫn tiếng Anh & CLB',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$totalTours gợi ý tại Hà Nội · Đã lưu $savedCount',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

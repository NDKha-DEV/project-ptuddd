import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../assessment/domain/scoring.dart';
import '../../../assessment/presentation/providers/attempt_history_provider.dart';
import '../../../assessment/presentation/screens/attempt_review_screen.dart';
import '../../../assessment/presentation/widgets/skill_stats_panel.dart';
import '../../data/models/exam_models.dart';
import '../../data/models/exercise.dart';
import '../../domain/exercise_catalog.dart';
import '../providers/exercises_provider.dart';

/// M3 - Luyện tập theo kỹ năng và thi thử tổng hợp.
class ExercisesScreen extends StatefulWidget {
  const ExercisesScreen({super.key});

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this);
  ExamSkill _skill = ExamSkill.listening;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ExercisesProvider>().load(),
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _practice(ExamSkill skill) {
    setState(() => _skill = skill);
    _tabs.animateTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExercisesProvider>();
    final catalog = provider.catalog;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Luyện tập'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Theo kỹ năng'),
            Tab(text: 'Thi thử'),
            Tab(text: 'Kết quả'),
          ],
        ),
      ),
      body: catalog == null
          ? provider.error != null
                ? ErrorView(
                    message: provider.error!,
                    onRetry: () => provider.load(force: true),
                  )
                : const LoadingView()
          : TabBarView(
              controller: _tabs,
              children: [
                _SkillPracticeTab(
                  catalog: catalog,
                  skill: _skill,
                  onSkillChanged: (s) => setState(() => _skill = s),
                ),
                _MockTestTab(catalog: catalog),
                _ResultsTab(catalog: catalog, onPractice: _practice),
              ],
            ),
    );
  }
}

Color _skillAccent(BuildContext context, ExamSkill? skill) {
  final scheme = Theme.of(context).colorScheme;
  return switch (skill) {
    ExamSkill.listening => scheme.primary,
    ExamSkill.reading => AppTheme.infoColor(context),
    ExamSkill.writing => AppTheme.purpleAccent(context),
    ExamSkill.speaking => AppTheme.orangeAccent(context),
    null => AppTheme.indigoAccent(context),
  };
}

IconData _skillIcon(ExamSkill? skill) => switch (skill) {
  ExamSkill.listening => Icons.headphones_rounded,
  ExamSkill.reading => Icons.menu_book_rounded,
  ExamSkill.writing => Icons.edit_note_rounded,
  ExamSkill.speaking => Icons.record_voice_over_rounded,
  null => Icons.assignment_turned_in_rounded,
};

class _SkillPracticeTab extends StatelessWidget {
  const _SkillPracticeTab({
    required this.catalog,
    required this.skill,
    required this.onSkillChanged,
  });

  final ExerciseCatalog catalog;
  final ExamSkill skill;
  final ValueChanged<ExamSkill> onSkillChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = _skillAccent(context, skill);
    final exercises = catalog.practiceFor(skill);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        SegmentedButton<ExamSkill>(
          segments: [
            for (final s in ExamSkill.values)
              ButtonSegment(value: s, label: Text(s.labelVi)),
          ],
          selected: {skill},
          showSelectedIcon: false,
          onSelectionChanged: (set) => onSkillChanged(set.first),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              Icon(_skillIcon(skill), size: 18, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  skill.isAutoGraded
                      ? 'Chấm điểm tự động, có đáp án và giải thích tiếng Việt.'
                      : 'Làm bài, đối chiếu bài mẫu và tự chấm theo rubric B1.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < exercises.length; i++) ...[
          _ExerciseTile(exercise: exercises[i], skill: skill),
          if (i < exercises.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _MockTestTab extends StatelessWidget {
  const _MockTestTab({required this.catalog});

  final ExerciseCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mockTests = catalog.mockTests;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: AppTheme.heroGradient(context),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Đề tổng hợp đủ 4 kỹ năng, một đồng hồ đếm ngược cho cả bài. '
                  'Ngân hàng hiện có ${catalog.sets.length} đề, ${catalog.questionCount} câu trắc nghiệm.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < mockTests.length; i++) ...[
          _ExerciseTile(exercise: mockTests[i]),
          if (i < mockTests.length - 1) const SizedBox(height: 10),
        ],
        if (mockTests.isEmpty)
          Center(
            child: Text(
              'Chưa có đề thi thử.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({required this.exercise, this.skill});

  final Exercise exercise;
  final ExamSkill? skill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = _skillAccent(context, exercise.isMock ? null : skill);
    final best = context.watch<AttemptHistoryProvider>().bestScoreFor(
      exercise.id,
    );
    final details = [
      '${exercise.durationMinutes} phút',
      if (exercise.questionCount > 0) '${exercise.questionCount} câu',
      if (exercise.taskCount > 0) '${exercise.taskCount} đề Viết/Nói',
    ].join(' · ');
    final success = AppTheme.successColor(context);

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _skillIcon(exercise.isMock ? null : skill),
            color: accent,
            size: 22,
          ),
        ),
        title: Text(
          exercise.isMock ? exercise.title : exercise.examSet.title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                exercise.examSet.topic,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      details,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        trailing: best == null
            ? Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant)
            : Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: (best >= Scoring.passPercent ? success : scheme.error)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$best%',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: best >= Scoring.passPercent ? success : scheme.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
        onTap: () => context.push(AppRoutes.exerciseDetail(exercise.id)),
      ),
    );
  }
}

class _ResultsTab extends StatelessWidget {
  const _ResultsTab({required this.catalog, required this.onPractice});

  final ExerciseCatalog catalog;
  final ValueChanged<ExamSkill> onPractice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final success = AppTheme.successColor(context);
    final history = context.watch<AttemptHistoryProvider>();
    final attempts = history.attempts;
    final format = DateFormat('HH:mm dd/MM');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        SkillStatsPanel(summary: history.summary, onPractice: onPractice),
        const SizedBox(height: 20),
        Text(
          'Lịch sử làm bài (${attempts.length})',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        if (attempts.isEmpty)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: Column(
                children: [
                  Icon(
                    Icons.fact_check_outlined,
                    size: 40,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Chưa có bài nào. Làm một bài luyện tập để xem thống kê.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        for (final attempt in attempts)
          if (catalog.byId(attempt.exerciseId) case final exercise?) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                title: Text(
                  exercise.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${format.format(attempt.completedAt.toLocal())} · '
                  '${attempt.durationMinutes} phút',
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: (attempt.scorePercent >= Scoring.passPercent
                            ? success
                            : scheme.error)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${attempt.scorePercent}%',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: attempt.scorePercent >= Scoring.passPercent
                          ? success
                          : scheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AttemptReviewScreen(
                      exercise: exercise,
                      attempt: attempt,
                    ),
                  ),
                ),
              ),
            ),
          ],
      ],
    );
  }
}

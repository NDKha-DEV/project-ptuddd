import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../assessment/domain/rubrics.dart';
import '../../../assessment/presentation/providers/attempt_history_provider.dart';
import '../../../assessment/presentation/widgets/attempt_result_view.dart';
import '../../../assessment/presentation/widgets/rubric_checklist.dart';
import '../../data/models/exam_models.dart';
import '../../data/models/exercise.dart';
import '../providers/exercise_session.dart';
import '../providers/exercises_provider.dart';
import '../widgets/audio_player_bar.dart';
import '../widgets/productive_task_view.dart';
import '../widgets/question_card.dart';
import '../../../learning_path/data/models/skill_scores.dart';
import '../../../learning_path/presentation/providers/learning_path_provider.dart';

/// M3 - Làm bài. M4 mở màn này qua `AppRoutes.exerciseDetail(id)`.
class ExerciseDetailScreen extends StatefulWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ExercisesProvider>().load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExercisesProvider>();
    final catalog = provider.catalog;
    if (catalog == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bài tập')),
        body: provider.error != null
            ? ErrorView(
                message: provider.error!,
                onRetry: () => provider.load(force: true),
              )
            : const LoadingView(),
      );
    }
    final exercise = catalog.byId(widget.exerciseId);
    if (exercise == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bài tập')),
        body: ErrorView(
          message: 'Không tìm thấy bài tập ${widget.exerciseId}.',
        ),
      );
    }
    return _ExerciseRunner(key: ValueKey(exercise.id), exercise: exercise);
  }
}

class _ExerciseRunner extends StatefulWidget {
  const _ExerciseRunner({super.key, required this.exercise});

  final Exercise exercise;

  @override
  State<_ExerciseRunner> createState() => _ExerciseRunnerState();
}

class _ExerciseRunnerState extends State<_ExerciseRunner> {
  late ExerciseSession _session;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _session = _newSession();
  }

  ExerciseSession _newSession() =>
      ExerciseSession(widget.exercise)..addListener(_onSessionChanged);

  Future<void> _onSessionChanged() async {
    final attempt = _session.attempt;
    if (_session.phase == SessionPhase.finished && attempt != null && !_saved) {
      _saved = true;
      try {
        await context.read<AttemptHistoryProvider>().add(attempt);
        if (mounted) {
          final pathProvider = context.read<LearningPathProvider>();
          for (final result in attempt.skillResults) {
            final skill = switch (result.skill) {
              ExamSkill.listening => SkillType.listening,
              ExamSkill.reading => SkillType.reading,
              ExamSkill.writing => SkillType.writing,
              ExamSkill.speaking => SkillType.speaking,
            };
            await pathProvider.applyExerciseAttempt(
              skill: skill,
              scorePercent: result.scorePercent,
            );
          }
        }
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Không thể lưu kết quả lên máy chủ. Vui lòng kiểm tra kết nối mạng.',
            ),
          ),
        );
      }
    }
  }

  void _restart() {
    setState(() {
      _session
        ..removeListener(_onSessionChanged)
        ..dispose();
      _saved = false;
      _session = _newSession();
    });
  }

  @override
  void dispose() {
    _session
      ..removeListener(_onSessionChanged)
      ..dispose();
    super.dispose();
  }

  Future<bool> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thoát bài làm?'),
        content: const Text('Bài làm chưa nộp sẽ không được lưu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Làm tiếp'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Thoát'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _session,
      child: Consumer<ExerciseSession>(
        builder: (context, session, _) {
          final busy =
              session.phase == SessionPhase.inProgress ||
              session.phase == SessionPhase.selfAssess;
          return PopScope(
            canPop: !busy,
            onPopInvokedWithResult: (didPop, _) async {
              if (didPop) return;
              final navigator = Navigator.of(context);
              if (await _confirmLeave() && mounted) navigator.pop();
            },
            child: switch (session.phase) {
              SessionPhase.intro => _IntroView(session: session),
              SessionPhase.inProgress => _WorkView(session: session),
              SessionPhase.selfAssess => _SelfAssessView(session: session),
              SessionPhase.finished => Scaffold(
                appBar: AppBar(title: const Text('Kết quả')),
                body: AttemptResultView(
                  exercise: session.exercise,
                  attempt: session.attempt!,
                  actions: [
                    FilledButton.icon(
                      onPressed: _restart,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Làm lại'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go(AppRoutes.exercises),
                      icon: const Icon(Icons.list_rounded),
                      label: const Text('Danh sách bài'),
                    ),
                  ],
                ),
              ),
            },
          );
        },
      ),
    );
  }
}

class _IntroView extends StatelessWidget {
  const _IntroView({required this.session});

  final ExerciseSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final exercise = session.exercise;
    final best = context.watch<AttemptHistoryProvider>().bestScoreFor(
      exercise.id,
    );
    return Scaffold(
      appBar: AppBar(title: Text(exercise.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient(context),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.examSet.topic,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  exercise.examSet.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HeroMetaPill(
                      icon: Icons.timer_outlined,
                      label: '${exercise.durationMinutes} phút',
                    ),
                    if (exercise.questionCount > 0)
                      _HeroMetaPill(
                        icon: Icons.quiz_outlined,
                        label: '${exercise.questionCount} câu trắc nghiệm',
                      ),
                    if (exercise.taskCount > 0)
                      _HeroMetaPill(
                        icon: Icons.edit_outlined,
                        label: '${exercise.taskCount} đề Viết/Nói',
                      ),
                    if (best != null)
                      _HeroMetaPill(
                        icon: Icons.emoji_events_outlined,
                        label: 'Tốt nhất $best%',
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Cấu trúc bài làm', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          for (var i = 0; i < exercise.sections.length; i++) ...[
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                leading: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  '${exercise.sections[i].skill.labelVi} · ${exercise.sections[i].durationMinutes} phút',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(exercise.sections[i].instructionsVi),
                ),
              ),
            ),
            if (i < exercise.sections.length - 1) const SizedBox(height: 10),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Đồng hồ đếm ngược bắt đầu khi bấm "Bắt đầu" và tự nộp bài khi hết giờ.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: session.start,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Bắt đầu'),
          ),
        ],
      ),
    );
  }
}

class _HeroMetaPill extends StatelessWidget {
  const _HeroMetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _WorkView extends StatelessWidget {
  const _WorkView({required this.session});

  final ExerciseSession session;

  Future<void> _submit(BuildContext context) async {
    final missing = session.questionCount - session.answeredCount;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nộp bài?'),
        content: Text(
          missing > 0
              ? 'Bạn còn $missing câu chưa trả lời. Câu bỏ trống tính sai.'
              : 'Bạn đã trả lời tất cả câu hỏi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Làm tiếp'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Nộp bài'),
          ),
        ],
      ),
    );
    if (ok ?? false) session.finishWork();
  }

  @override
  Widget build(BuildContext context) {
    final step = session.currentStep;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(step.section.title),
        actions: [
          _CountdownChip(seconds: session.remainingSeconds),
          const SizedBox(width: 12),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: _StepStrip(session: session),
        ),
      ),
      body: step.group != null
          ? _GroupView(
              key: ValueKey(step.group!.id),
              session: session,
              section: step.section,
              group: step.group!,
            )
          : ProductiveTaskView(
              key: ValueKey(step.task!.id),
              skill: step.section.skill,
              task: step.task!,
              initialText: session.responseOf(step.task!.id),
              onChanged: (text) => session.updateResponse(step.task!.id, text),
            ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                OutlinedButton(
                  onPressed: session.isFirstStep ? null : session.previous,
                  child: const Text('Trước'),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${session.stepIndex + 1}/${session.steps.length}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const Spacer(),
                if (session.isLastStep)
                  FilledButton(
                    onPressed: () => _submit(context),
                    child: const Text('Nộp bài'),
                  )
                else
                  FilledButton(
                    onPressed: session.next,
                    child: const Text('Tiếp'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountdownChip extends StatelessWidget {
  const _CountdownChip({required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final urgent = seconds <= 60;
    return Chip(
      key: const ValueKey('countdown'),
      avatar: Icon(
        Icons.timer_outlined,
        size: 17,
        color: urgent ? scheme.onError : scheme.primary,
      ),
      backgroundColor: urgent ? scheme.error : scheme.primaryContainer,
      side: BorderSide.none,
      label: Text(
        formatClock(Duration(seconds: seconds)),
        style: TextStyle(
          color: urgent ? scheme.onError : scheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Dải số trang để nhảy nhanh; trang đã làm xong được tô màu.
class _StepStrip extends StatelessWidget {
  const _StepStrip({required this.session});

  final ExerciseSession session;

  bool _done(SessionStep step) {
    final group = step.group;
    if (group != null) {
      return group.questions.every((q) => session.answerOf(q.id) != null);
    }
    return session.responseOf(step.task!.id).trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 48,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        itemCount: session.steps.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final current = i == session.stepIndex;
          final done = _done(session.steps[i]);
          return InkWell(
            onTap: () => session.goTo(i),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: current
                    ? scheme.primary
                    : done
                    ? scheme.primaryContainer
                    : scheme.surface,
                border: Border.all(
                  color: current
                      ? scheme.primary
                      : done
                      ? scheme.primary.withValues(alpha: 0.4)
                      : scheme.outlineVariant,
                  width: current ? 2 : 1,
                ),
              ),
              child: Text(
                '${i + 1}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: current
                      ? scheme.onPrimary
                      : done
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GroupView extends StatelessWidget {
  const _GroupView({
    super.key,
    required this.session,
    required this.section,
    required this.group,
  });

  final ExerciseSession session;
  final ExamSection section;
  final QuestionGroup group;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final questions = section.questions;
    final audio = group.audio;
    final passage = group.passage;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Text(group.title, style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        if (audio != null) ...[
          AudioPlayerBar(key: ValueKey(audio), assetPath: audio),
          const SizedBox(height: 14),
        ],
        if (passage != null) ...[
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SelectableText(passage, style: theme.textTheme.bodyLarge),
            ),
          ),
          const SizedBox(height: 14),
        ],
        for (final question in group.questions)
          QuestionCard(
            number: questions.indexOf(question) + 1,
            question: question,
            selected: session.answerOf(question.id),
            onSelect: (i) => session.selectAnswer(question.id, i),
          ),
      ],
    );
  }
}

class _SelfAssessView extends StatelessWidget {
  const _SelfAssessView({required this.session});

  final ExerciseSession session;

  bool get _allRated => session.productiveTasks.every((task) {
    final criteria = B1Rubrics.forSkill(session.skillOfTask(task));
    return criteria.every((c) => session.rubricOf(task.id, c.id) != null);
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tự đánh giá Viết/Nói')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'Đọc bài mẫu, so với bài của bạn rồi chấm từng tiêu chí (0–3). '
              'Nghe/Đọc đã được chấm tự động.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 14),
          for (final task in session.productiveTasks)
            Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(task.title, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 10),
                    Text('Bài của bạn', style: theme.textTheme.labelLarge),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Text(
                        session.responseOf(task.id).trim().isEmpty
                            ? '(Không có)'
                            : session.responseOf(task.id).trim(),
                      ),
                    ),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text('Bài mẫu đối chiếu'),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [SelectableText(task.sampleAnswer)],
                    ),
                    RubricChecklist(
                      criteria: B1Rubrics.forSkill(session.skillOfTask(task)),
                      valueOf: (id) => session.rubricOf(task.id, id),
                      onChanged: (id, points) =>
                          session.rate(task.id, id, points),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _allRated ? session.submitSelfAssessment : null,
            child: Text(_allRated ? 'Xem kết quả' : 'Chấm đủ các tiêu chí'),
          ),
        ),
      ),
    );
  }
}

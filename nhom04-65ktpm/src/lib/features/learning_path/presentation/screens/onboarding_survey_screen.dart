import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/assessment_result_model.dart';
import '../../data/models/skill_scores.dart';
import '../../domain/services/learning_path_generator.dart';
import '../providers/learning_path_provider.dart';

/// M4 - Màn hình khảo sát đầu vào B1 gồm 2 bước (có tùy chọn bỏ qua mini-quiz).
class OnboardingSurveyScreen extends StatefulWidget {
  const OnboardingSurveyScreen({
    super.key,
    this.onCompleted,
    this.initialDate,
  });

  final VoidCallback? onCompleted;
  final DateTime? initialDate;

  @override
  State<OnboardingSurveyScreen> createState() => _OnboardingSurveyScreenState();
}

class _OnboardingSurveyScreenState extends State<OnboardingSurveyScreen> {
  int _step = 0;
  late DateTime _examDate;
  int _dailyMinutes = 45;
  final Map<SkillType, int> _confidenceLevels = {
    for (final skill in SkillType.coreSkills) skill: 3,
  };
  final Map<String, int> _quizAnswers = {};

  DateTime get _today {
    final base = widget.initialDate ?? DateTime.now();
    return DateTime(base.year, base.month, base.day);
  }

  @override
  void initState() {
    super.initState();
    _examDate = _today.add(const Duration(days: 56));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final latest = context.read<LearningPathProvider>().latestAssessment;
      if (latest == null) return;
      final parsedExam = DateTime.tryParse(latest.examDate);
      setState(() {
        _dailyMinutes = latest.dailyMinutes;
        if (parsedExam != null && !parsedExam.isBefore(_today)) {
          _examDate = parsedExam;
        }
      });
    });
  }

  Future<void> _pickExamDate() async {
    final firstDate = _today;
    final lastDate = _today.add(const Duration(days: 365));
    final initial = _examDate.isBefore(firstDate) ? firstDate : _examDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Chọn ngày dự kiến thi B1',
    );
    if (picked != null && mounted) {
      setState(() => _examDate = picked);
    }
  }

  Future<void> _submit({required bool skipMiniQuiz}) async {
    final provider = context.read<LearningPathProvider>();
    final plan = await provider.createPlanFromAssessment(
      examDate: _examDate,
      dailyMinutes: _dailyMinutes,
      confidenceLevels: Map<SkillType, int>.from(_confidenceLevels),
      quizAnswers: Map<String, int>.from(_quizAnswers),
      skipMiniQuiz: skipMiniQuiz,
    );
    if (!mounted || plan == null) return;

    widget.onCompleted?.call();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LearningPathProvider>();
    final questions = provider.miniDiagnosticQuestions;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stepTwoFraction = questions.isEmpty
        ? 1.0
        : 0.5 + 0.5 * (_quizAnswers.length / questions.length);
    final progressValue = _step == 0 ? 0.5 : stepTwoFraction.clamp(0.5, 1.0);

    return Scaffold(
      appBar: AppBar(title: const Text('Khảo sát đầu vào B1')),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: scheme.outlineVariant),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _step == 0
                            ? 'Bước 1/2 · Mục tiêu & tự đánh giá'
                            : 'Bước 2/2 · Kiểm tra nhanh (${_quizAnswers.length}/${questions.length} câu)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${(progressValue * 100).round()}%',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onPrimaryContainer,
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
                    value: progressValue,
                    minHeight: 7,
                  ),
                ),
              ],
            ),
          ),
          if (provider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: scheme.onErrorContainer),
                    const SizedBox(width: 8),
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
            ),
          Expanded(
            child: _step == 0
                ? _buildStepOne(context, provider.isSaving)
                : _buildStepTwo(context, questions, provider.isSaving),
          ),
        ],
      ),
    );
  }

  Widget _buildStepOne(BuildContext context, bool isSaving) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final formattedExam = LearningPathGenerator.formatDate(_examDate);
    final daysUntil = _examDate.difference(_today).inDays;

    return ListView(
      key: const ValueKey('survey_step_1'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeader(
                  icon: Icons.event_rounded,
                  color: scheme.primary,
                  title: '1. Ngày dự kiến thi B1',
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              formattedExam,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              daysUntil < 7
                                  ? 'Chế độ ôn tập nước rút 7 ngày'
                                  : 'Còn $daysUntil ngày (${(daysUntil / 7).ceil()} tuần)',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: isSaving ? null : _pickExamDate,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          size: 18,
                        ),
                        label: const Text('Chọn ngày'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final weeks in const [4, 8, 12]) ...[
                      Expanded(
                        child: ChoiceChip(
                          label: Center(child: Text('$weeks tuần')),
                          showCheckmark: false,
                          selected: daysUntil == weeks * 7,
                          onSelected: isSaving
                              ? null
                              : (_) => setState(
                                  () => _examDate = _today.add(
                                    Duration(days: weeks * 7),
                                  ),
                                ),
                        ),
                      ),
                      if (weeks != 12) const SizedBox(width: 8),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeader(
                  icon: Icons.timer_outlined,
                  color: AppTheme.infoColor(context),
                  title: '2. Quỹ thời gian học mỗi ngày',
                ),
                const SizedBox(height: 6),
                Text(
                  'Mỗi ngày lộ trình sẽ đóng gói nhiệm vụ vừa khít quỹ thời gian này.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final minutes in AppConstants.dailyMinuteOptions) ...[
                      Expanded(
                        child: ChoiceChip(
                          label: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('$minutes phút/ngày'),
                            ),
                          ),
                          labelPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                          ),
                          showCheckmark: false,
                          selected: _dailyMinutes == minutes,
                          onSelected: isSaving
                              ? null
                              : (_) => setState(() => _dailyMinutes = minutes),
                        ),
                      ),
                      if (minutes != AppConstants.dailyMinuteOptions.last)
                        const SizedBox(width: 8),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeader(
                  icon: Icons.tune_rounded,
                  color: AppTheme.warningColor(context),
                  title: '3. Tự đánh giá mức tự tin 4 kỹ năng (1–5)',
                ),
                const SizedBox(height: 6),
                Text(
                  '1: Rất yếu · 3: Trung bình · 5: Tự tin thi B1',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                for (final skill in SkillType.coreSkills) ...[
                  _ConfidenceSelectorRow(
                    skill: skill,
                    value: _confidenceLevels[skill] ?? 3,
                    enabled: !isSaving,
                    onChanged: (level) =>
                        setState(() => _confidenceLevels[skill] = level),
                  ),
                  if (skill != SkillType.coreSkills.last)
                    const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: isSaving ? null : () => setState(() => _step = 1),
          icon: const Icon(Icons.arrow_forward_rounded),
          label: const Text('Tiếp tục kiểm tra nhanh (10 câu)'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: isSaving ? null : () => _submit(skipMiniQuiz: true),
          child: isSaving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Bỏ qua & tạo lộ trình nền tảng'),
        ),
      ],
    );
  }

  Widget _buildStepTwo(
    BuildContext context,
    List<MiniDiagnosticQuestion> questions,
    bool isSaving,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      key: const ValueKey('survey_step_2'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: scheme.primary.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.quiz_outlined, color: scheme.primary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mini Diagnostic (~5 phút)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Trả lời nhanh 10 câu đại diện để hệ thống cân đối chính xác hơn giữa Nghe, Đọc, Viết và Nói.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onPrimaryContainer.withValues(
                          alpha: 0.85,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < questions.length; i++) ...[
          _DiagnosticQuestionCard(
            index: i + 1,
            question: questions[i],
            selectedOption: _quizAnswers[questions[i].id],
            enabled: !isSaving,
            onSelected: (optionIndex) {
              setState(() => _quizAnswers[questions[i].id] = optionIndex);
            },
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: isSaving ? null : () => _submit(skipMiniQuiz: false),
          icon: isSaving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome_rounded),
          label: const Text('Tạo lộ trình của tôi'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: isSaving ? null : () => setState(() => _step = 0),
                child: const Text('Quay lại Bước 1'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextButton(
                onPressed: isSaving ? null : () => _submit(skipMiniQuiz: true),
                child: const Text('Bỏ qua kiểm tra'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.color,
    required this.title,
  });

  final IconData icon;
  final Color color;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }
}

class _ConfidenceSelectorRow extends StatelessWidget {
  const _ConfidenceSelectorRow({
    required this.skill,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final SkillType skill;
  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  IconData get _icon => switch (skill) {
    SkillType.listening => Icons.headphones_rounded,
    SkillType.reading => Icons.menu_book_rounded,
    SkillType.writing => Icons.edit_note_rounded,
    SkillType.speaking => Icons.record_voice_over_rounded,
    SkillType.vocabulary => Icons.translate_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(_icon, size: 17, color: scheme.primary),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                skill.labelVi,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Mức $value/5',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var level = 1; level <= 5; level++) ...[
              Expanded(
                child: ChoiceChip(
                  label: Center(child: Text('$level')),
                  labelPadding: EdgeInsets.zero,
                  selected: value == level,
                  showCheckmark: false,
                  onSelected: enabled ? (_) => onChanged(level) : null,
                ),
              ),
              if (level < 5) const SizedBox(width: 6),
            ],
          ],
        ),
      ],
    );
  }
}

class _DiagnosticQuestionCard extends StatelessWidget {
  const _DiagnosticQuestionCard({
    required this.index,
    required this.question,
    required this.selectedOption,
    required this.enabled,
    required this.onSelected,
  });

  final int index;
  final MiniDiagnosticQuestion question;
  final int? selectedOption;
  final bool enabled;
  final ValueChanged<int> onSelected;

  static const _letters = ['A', 'B', 'C', 'D', 'E', 'F'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Câu $index',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    question.skill.labelVi,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSecondaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              question.prompt,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < question.options.length; i++) ...[
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: enabled ? () => onSelected(i) : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: selectedOption == i
                        ? scheme.primaryContainer.withValues(alpha: 0.65)
                        : scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selectedOption == i
                          ? scheme.primary
                          : scheme.outlineVariant,
                      width: selectedOption == i ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selectedOption == i
                              ? scheme.primary
                              : scheme.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selectedOption == i
                                ? scheme.primary
                                : scheme.outlineVariant,
                          ),
                        ),
                        child: Text(
                          i < _letters.length ? _letters[i] : '${i + 1}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: selectedOption == i
                                ? scheme.onPrimary
                                : scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          question.options[i],
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: selectedOption == i
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (i < question.options.length - 1) const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

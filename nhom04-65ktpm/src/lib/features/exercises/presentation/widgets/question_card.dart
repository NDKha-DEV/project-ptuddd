import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/exam_models.dart';

/// Câu hỏi trắc nghiệm. Khi [review] = true: tô đáp án đúng/sai và hiện giải thích.
class QuestionCard extends StatelessWidget {
  const QuestionCard({
    super.key,
    required this.number,
    required this.question,
    this.selected,
    this.onSelect,
    this.review = false,
  });

  final int number;
  final Question question;
  final int? selected;
  final ValueChanged<int>? onSelect;
  final bool review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final success = AppTheme.successColor(context);
    final correct = question.isCorrect(selected);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                    'Câu $number',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    question.prompt,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (review) ...[
                  const SizedBox(width: 8),
                  Icon(
                    correct
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: correct ? success : scheme.error,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < question.options.length; i++)
              _OptionTile(
                label: Question.optionLabel(i),
                text: question.options[i],
                selected: selected == i,
                state: !review
                    ? _OptionState.normal
                    : i == question.answerIndex
                    ? _OptionState.correct
                    : selected == i
                    ? _OptionState.wrong
                    : _OptionState.normal,
                onTap: review || onSelect == null ? null : () => onSelect!(i),
              ),
            if (review) ...[
              if (selected == null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Bạn chưa chọn đáp án.',
                    style: TextStyle(
                      color: scheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                      color: AppTheme.warningColor(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  'Đáp án ${Question.optionLabel(question.answerIndex)}. ',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(text: question.explanationVi),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum _OptionState { normal, correct, wrong }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.text,
    required this.selected,
    required this.state,
    this.onTap,
  });

  final String label;
  final String text;
  final bool selected;
  final _OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final success = AppTheme.successColor(context);
    final (Color border, Color fill, Color badgeBg, Color badgeFg) =
        switch (state) {
          _OptionState.correct => (
            success,
            success.withValues(alpha: 0.12),
            success,
            Colors.white,
          ),
          _OptionState.wrong => (
            scheme.error,
            scheme.errorContainer,
            scheme.error,
            scheme.onError,
          ),
          _OptionState.normal when selected => (
            scheme.primary,
            scheme.primaryContainer.withValues(alpha: 0.6),
            scheme.primary,
            scheme.onPrimary,
          ),
          _OptionState.normal => (
            scheme.outlineVariant,
            scheme.surfaceContainerLow,
            scheme.surface,
            scheme.onSurfaceVariant,
          ),
        };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: border, width: selected ? 1.6 : 1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: state == _OptionState.normal && !selected
                          ? scheme.outlineVariant
                          : badgeBg,
                    ),
                  ),
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: badgeFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

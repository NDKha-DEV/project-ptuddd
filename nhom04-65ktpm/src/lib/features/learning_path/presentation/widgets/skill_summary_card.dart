import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/assessment_result_model.dart';
import '../../data/models/skill_scores.dart';

/// Thẻ hiển thị phân tích 4 kỹ năng B1 (điểm hiện tại, mức phân loại và kỹ năng ưu tiên).
class SkillSummaryCard extends StatelessWidget {
  const SkillSummaryCard({
    super.key,
    required this.currentScores,
    this.initialScores,
    this.title = 'Phân tích 4 kỹ năng B1',
  });

  final SkillScores currentScores;
  final SkillScores? initialScores;
  final String title;

  Color _colorForTier(BuildContext context, SkillLevelTier tier) {
    final scheme = Theme.of(context).colorScheme;
    switch (tier) {
      case SkillLevelTier.needsFoundation:
        return scheme.error;
      case SkillLevelTier.intermediate:
        return AppTheme.warningColor(context);
      case SkillLevelTier.good:
        return AppTheme.successColor(context);
    }
  }

  IconData _iconForSkill(SkillType skill) {
    switch (skill) {
      case SkillType.listening:
        return Icons.headphones_rounded;
      case SkillType.reading:
        return Icons.menu_book_rounded;
      case SkillType.writing:
        return Icons.edit_note_rounded;
      case SkillType.speaking:
        return Icons.record_voice_over_rounded;
      case SkillType.vocabulary:
        return Icons.translate_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final weakest = currentScores.weakestSkill;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.insights_rounded,
                    size: 20,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'TB: ${currentScores.averageScore.round()}/100',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < SkillType.coreSkills.length; i++) ...[
              _SkillProgressRow(
                skill: SkillType.coreSkills[i],
                icon: _iconForSkill(SkillType.coreSkills[i]),
                score: currentScores.scoreOf(SkillType.coreSkills[i]),
                initialScore: initialScores?.scoreOf(SkillType.coreSkills[i]),
                isWeakest: SkillType.coreSkills[i] == weakest,
                barColor: _colorForTier(
                  context,
                  SkillLevelTier.fromScore(
                    currentScores.scoreOf(SkillType.coreSkills[i]),
                  ),
                ),
              ),
              if (i < SkillType.coreSkills.length - 1)
                const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }
}

class _SkillProgressRow extends StatelessWidget {
  const _SkillProgressRow({
    required this.skill,
    required this.icon,
    required this.score,
    required this.initialScore,
    required this.isWeakest,
    required this.barColor,
  });

  final SkillType skill;
  final IconData icon;
  final int score;
  final int? initialScore;
  final bool isWeakest;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tier = SkillLevelTier.fromScore(score);
    final delta = initialScore == null ? 0 : score - initialScore!;
    final success = AppTheme.successColor(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: barColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 17, color: barColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    skill.labelVi,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (isWeakest)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Ưu tiên',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (delta != 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: (delta > 0 ? success : scheme.error).withValues(
                    alpha: 0.14,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  delta > 0 ? '+$delta' : '$delta',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: delta > 0 ? success : scheme.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              '$score/100',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: score / 100.0,
            minHeight: 8,
            color: barColor,
            backgroundColor: scheme.surfaceContainerHighest,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          tier.labelVi,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

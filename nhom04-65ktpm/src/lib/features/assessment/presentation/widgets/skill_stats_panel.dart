import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../exercises/data/models/exam_models.dart';
import '../../domain/skill_stats.dart';

/// Thống kê điểm theo 4 kỹ năng: trung bình, cao nhất, xu hướng 5 lần gần nhất.
class SkillStatsPanel extends StatelessWidget {
  const SkillStatsPanel({super.key, required this.summary, this.onPractice});

  final SkillStatsSummary summary;
  final ValueChanged<ExamSkill>? onPractice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final weakest = summary.weakestSkill;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (weakest != null) ...[
          Card(
            margin: EdgeInsets.zero,
            color: scheme.tertiaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: AppTheme.warningColor(context).withValues(alpha: 0.35),
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              leading: Icon(
                Icons.trending_down_rounded,
                color: scheme.onTertiaryContainer,
              ),
              title: Text(
                'Kỹ năng cần ưu tiên: ${weakest.labelVi}',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: scheme.onTertiaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                'Điểm trung bình ${summary.of(weakest).average}% – thấp nhất trong các kỹ năng đã làm.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onTertiaryContainer.withValues(alpha: 0.85),
                ),
              ),
              trailing: onPractice == null
                  ? null
                  : FilledButton.tonal(
                      onPressed: () => onPractice!(weakest),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: const Text('Luyện ngay'),
                    ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.2,
          children: [
            for (final skill in ExamSkill.values)
              _SkillTile(stat: summary.of(skill)),
          ],
        ),
      ],
    );
  }
}

class _SkillTile extends StatelessWidget {
  const _SkillTile({required this.stat});

  final SkillStat stat;

  Color _accent(BuildContext context, ExamSkill skill) {
    final scheme = Theme.of(context).colorScheme;
    return switch (skill) {
      ExamSkill.listening => scheme.primary,
      ExamSkill.reading => AppTheme.infoColor(context),
      ExamSkill.writing => AppTheme.purpleAccent(context),
      ExamSkill.speaking => AppTheme.orangeAccent(context),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final success = AppTheme.successColor(context);
    final accent = _accent(context, stat.skill);
    final trend = stat.trend;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  stat.skill.labelVi,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                if (trend != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (trend >= 0 ? success : scheme.error).withValues(
                        alpha: 0.14,
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      trend >= 0 ? '+$trend' : '$trend',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: trend >= 0 ? success : scheme.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              stat.hasData ? '${stat.average}%' : '–',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              stat.hasData
                  ? '${stat.attempts} lần · cao nhất ${stat.best}%'
                  : 'Chưa làm bài',
              style: theme.textTheme.bodySmall,
            ),
            const Spacer(),
            SizedBox(
              height: 28,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final score in stat.recent)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: FractionallySizedBox(
                          heightFactor: (score / 100).clamp(0.08, 1.0),
                          alignment: Alignment.bottomCenter,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

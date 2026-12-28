import 'package:flutter/material.dart';

import '../../data/models/material_models.dart';

/// Giao diện chi tiết chuyên đề Ngữ pháp B1: công thức, giải thích, ví dụ và lỗi cần tránh.
class GrammarDetailView extends StatelessWidget {
  const GrammarDetailView({super.key, required this.points});

  final List<GrammarPoint> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < points.length; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              initiallyExpanded: i == 0,
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 4,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              title: Text(
                points[i].title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  points[i].formula,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  points[i].explanationVi,
                  style: theme.textTheme.bodyMedium,
                ),
                if (points[i].signalWords.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Dấu hiệu nhận biết',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  for (final signal in points[i].signalWords)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text('• $signal', style: theme.textTheme.bodySmall),
                    ),
                ],
                if (points[i].examples.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Ví dụ minh họa', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 6),
                  for (final ex in points[i].examples)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest.withValues(
                          alpha: 0.6,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ex.sentence, style: theme.textTheme.bodyMedium),
                          const SizedBox(height: 2),
                          Text(
                            ex.meaningVi,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                if (points[i].mistakes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Lỗi thường gặp', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 6),
                  for (final m in points[i].mistakes)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '✗ ${m.wrong}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.error,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '✓ ${m.correct}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.green.shade800,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(m.noteVi, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

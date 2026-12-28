import 'package:flutter/material.dart';

import '../../domain/rubrics.dart';

/// Bảng tự chấm theo rubric: mỗi tiêu chí chọn 1 trong 4 mức 0–3.
class RubricChecklist extends StatelessWidget {
  const RubricChecklist({
    super.key,
    required this.criteria,
    required this.valueOf,
    this.onChanged,
  });

  final List<RubricCriterion> criteria;
  final int? Function(String criterionId) valueOf;

  /// null = chỉ xem (ví dụ khi xem lại lịch sử).
  final void Function(String criterionId, int points)? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final criterion in criteria) ...[
          Text(
            criterion.titleVi,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final level in criterion.levels) ...[
                Expanded(
                  child: ChoiceChip(
                    label: Center(child: Text('${level.points}')),
                    showCheckmark: false,
                    labelPadding: EdgeInsets.zero,
                    selected: valueOf(criterion.id) == level.points,
                    onSelected: onChanged == null
                        ? null
                        : (_) => onChanged!(criterion.id, level.points),
                  ),
                ),
                if (level != criterion.levels.last) const SizedBox(width: 6),
              ],
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 14),
            child: Text(
              _description(criterion),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
  }

  String _description(RubricCriterion criterion) {
    final value = valueOf(criterion.id);
    if (value == null) return 'Chọn mức phù hợp với bài của bạn.';
    return criterion.levels.firstWhere((l) => l.points == value).descriptionVi;
  }
}

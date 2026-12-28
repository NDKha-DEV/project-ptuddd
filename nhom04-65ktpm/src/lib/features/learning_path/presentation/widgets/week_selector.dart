import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/learning_path_model.dart';

/// Thanh cuộn ngang chọn tuần trong lộ trình học tập.
class WeekSelector extends StatelessWidget {
  const WeekSelector({
    super.key,
    required this.weeks,
    required this.selectedWeekNumber,
    required this.currentWeekNumber,
    required this.onWeekSelected,
  });

  final List<WeekPlan> weeks;
  final int selectedWeekNumber;
  final int currentWeekNumber;
  final ValueChanged<int> onWeekSelected;

  @override
  Widget build(BuildContext context) {
    if (weeks.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final success = AppTheme.successColor(context);

    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: weeks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final week = weeks[index];
          final isSelected = week.weekNumber == selectedWeekNumber;
          final isCurrent = week.weekNumber == currentWeekNumber;
          final percent = (week.completionRate * 100).round();

          final backgroundColor = isSelected
              ? scheme.primary
              : scheme.surface;
          final borderColor = isSelected
              ? scheme.primary
              : isCurrent
              ? scheme.primary.withValues(alpha: 0.55)
              : scheme.outlineVariant;
          final titleColor = isSelected ? scheme.onPrimary : scheme.onSurface;
          final subColor = isSelected
              ? scheme.onPrimary.withValues(alpha: 0.85)
              : scheme.onSurfaceVariant;

          return Material(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onWeekSelected(week.weekNumber),
              child: Container(
                width: 112,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: borderColor,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Tuần ${week.weekNumber}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: titleColor,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (week.isCompleted)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: isSelected ? scheme.onPrimary : success,
                          )
                        else if (isCurrent)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? scheme.onPrimary
                                  : scheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    Text(
                      week.isCompleted ? 'Hoàn thành' : '$percent% xong',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: subColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: week.completionRate.clamp(0.0, 1.0),
                        minHeight: 4,
                        color: isSelected
                            ? scheme.onPrimary
                            : week.isCompleted
                            ? success
                            : scheme.primary,
                        backgroundColor: isSelected
                            ? scheme.onPrimary.withValues(alpha: 0.25)
                            : scheme.surfaceContainerHighest,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/daily_task_model.dart';
import '../../data/models/learning_path_model.dart';
import '../../data/models/skill_scores.dart';

/// Thẻ hiển thị kế hoạch 1 ngày và danh sách nhiệm vụ `DailyTask`.
class DayTaskCard extends StatefulWidget {
  const DayTaskCard({
    super.key,
    required this.day,
    required this.onToggleTask,
    required this.onOpenTask,
    this.isToday = false,
    this.initiallyExpanded = false,
  });

  final DayPlan day;
  final ValueChanged<DailyTask> onToggleTask;
  final ValueChanged<DailyTask> onOpenTask;
  final bool isToday;
  final bool initiallyExpanded;

  @override
  State<DayTaskCard> createState() => _DayTaskCardState();
}

class _DayTaskCardState extends State<DayTaskCard> {
  late bool _expanded = widget.initiallyExpanded || widget.isToday;

  @override
  void didUpdateWidget(covariant DayTaskCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isToday && !oldWidget.isToday) {
      _expanded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final success = AppTheme.successColor(context);
    final day = widget.day;
    final doneCount = day.tasks.where((task) => task.isCompleted).length;

    final statusColor = day.isCompleted
        ? success
        : widget.isToday
        ? scheme.primary
        : scheme.onSurfaceVariant;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: widget.isToday
            ? BorderSide(color: scheme.primary, width: 1.5)
            : BorderSide(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(16),
              bottom: Radius.circular(_expanded ? 0 : 16),
            ),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: day.isCompleted
                          ? success.withValues(alpha: 0.14)
                          : widget.isToday
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      day.isCompleted
                          ? Icons.check_circle_rounded
                          : widget.isToday
                          ? Icons.today_rounded
                          : Icons.calendar_today_outlined,
                      size: 20,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Ngày ${day.dayIndex} · ${day.date}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (widget.isToday)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Hôm nay',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Trọng tâm: ${day.focusSkill.labelVi} · ${day.totalMinutes} phút · $doneCount/${day.tasks.length} xong',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Column(
                children: [
                  for (var i = 0; i < day.tasks.length; i++) ...[
                    _DailyTaskTile(
                      task: day.tasks[i],
                      onToggle: () => widget.onToggleTask(day.tasks[i]),
                      onOpen: () => widget.onOpenTask(day.tasks[i]),
                    ),
                    if (i < day.tasks.length - 1) const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DailyTaskTile extends StatelessWidget {
  const _DailyTaskTile({
    required this.task,
    required this.onToggle,
    required this.onOpen,
  });

  final DailyTask task;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  Color _skillColor(BuildContext context, SkillType skill) {
    final scheme = Theme.of(context).colorScheme;
    switch (skill) {
      case SkillType.listening:
        return scheme.primary;
      case SkillType.reading:
        return AppTheme.infoColor(context);
      case SkillType.writing:
        return AppTheme.purpleAccent(context);
      case SkillType.speaking:
        return AppTheme.orangeAccent(context);
      case SkillType.vocabulary:
        return AppTheme.indigoAccent(context);
    }
  }

  IconData _skillIcon(SkillType skill) {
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
    final badgeColor = _skillColor(context, task.skill);

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 10, 12, 10),
      decoration: BoxDecoration(
        color: task.isCompleted
            ? scheme.surfaceContainer.withValues(alpha: 0.65)
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: task.isCompleted
              ? scheme.outlineVariant.withValues(alpha: 0.7)
              : scheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: task.isCompleted,
                onChanged: (_) => onToggle(),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    task.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      decoration: task.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                      color: task.isCompleted
                          ? scheme.onSurfaceVariant
                          : scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _MetaChip(
                        icon: _skillIcon(task.skill),
                        label: task.skill.labelVi,
                        color: badgeColor,
                      ),
                      _MetaChip(
                        icon: Icons.schedule_rounded,
                        label: '${task.estimatedMinutes}p',
                        color: scheme.secondary,
                      ),
                      _MetaChip(
                        label: task.targetModule == TargetModule.m2
                            ? 'M2 Tài liệu'
                            : 'M3 Bài tập',
                        color: scheme.tertiary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: onOpen,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Học ngay'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    this.icon,
    required this.label,
    required this.color,
  });

  final IconData? icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

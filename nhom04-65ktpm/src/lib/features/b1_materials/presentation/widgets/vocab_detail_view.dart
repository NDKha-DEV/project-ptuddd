import 'package:flutter/material.dart';

import '../../data/models/material_models.dart';

enum _VocabFilter { all, unlearned, learned }

/// Giao diện chi tiết bộ từ vựng B1: phiên âm IPA, nghĩa, ví dụ và đánh dấu đã thuộc.
class VocabDetailView extends StatefulWidget {
  const VocabDetailView({
    super.key,
    required this.items,
    required this.learnedVocabIds,
    required this.onToggleLearned,
  });

  final List<VocabItem> items;
  final Set<String> learnedVocabIds;
  final ValueChanged<String> onToggleLearned;

  @override
  State<VocabDetailView> createState() => _VocabDetailViewState();
}

class _VocabDetailViewState extends State<VocabDetailView> {
  String _query = '';
  _VocabFilter _filter = _VocabFilter.all;
  bool _hideMeaning = false;
  final Set<String> _revealedIds = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = widget.items.length;
    final learnedCount = widget.items
        .where((e) => widget.learnedVocabIds.contains(e.id))
        .length;
    final q = _query.trim().toLowerCase();

    final visible = [
      for (final item in widget.items)
        if ((_filter == _VocabFilter.all ||
                (_filter == _VocabFilter.learned &&
                    widget.learnedVocabIds.contains(item.id)) ||
                (_filter == _VocabFilter.unlearned &&
                    !widget.learnedVocabIds.contains(item.id))) &&
            (q.isEmpty || item.matchesQuery(q)))
          item,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tiến độ ghi nhớ',
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      '$learnedCount / $total từ đã thuộc',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : learnedCount / total,
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: (val) => setState(() => _query = val),
          decoration: const InputDecoration(
            hintText: 'Tìm từ tiếng Anh hoặc nghĩa tiếng Việt...',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text('Tất cả ($total)'),
              selected: _filter == _VocabFilter.all,
              onSelected: (_) => setState(() => _filter = _VocabFilter.all),
            ),
            ChoiceChip(
              label: Text('Chưa thuộc (${total - learnedCount})'),
              selected: _filter == _VocabFilter.unlearned,
              onSelected: (_) =>
                  setState(() => _filter = _VocabFilter.unlearned),
            ),
            ChoiceChip(
              label: Text('Đã thuộc ($learnedCount)'),
              selected: _filter == _VocabFilter.learned,
              onSelected: (_) => setState(() => _filter = _VocabFilter.learned),
            ),
            FilterChip(
              label: const Text('Ẩn nghĩa tự kiểm tra'),
              selected: _hideMeaning,
              onSelected: (val) => setState(() {
                _hideMeaning = val;
                _revealedIds.clear();
              }),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('Không có từ vựng nào khớp bộ lọc.')),
          )
        else
          for (var i = 0; i < visible.length; i++)
            _VocabTile(
              index: widget.items.indexOf(visible[i]) + 1,
              item: visible[i],
              isLearned: widget.learnedVocabIds.contains(visible[i].id),
              hideMeaning: _hideMeaning && !_revealedIds.contains(visible[i].id),
              onPeek: () => setState(() {
                final id = visible[i].id;
                if (!_revealedIds.add(id)) _revealedIds.remove(id);
              }),
              onToggleLearned: () => widget.onToggleLearned(visible[i].id),
            ),
      ],
    );
  }
}

class _VocabTile extends StatelessWidget {
  const _VocabTile({
    required this.index,
    required this.item,
    required this.isLearned,
    required this.hideMeaning,
    required this.onPeek,
    required this.onToggleLearned,
  });

  final int index;
  final VocabItem item;
  final bool isLearned;
  final bool hideMeaning;
  final VoidCallback onPeek;
  final VoidCallback onToggleLearned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: isLearned
          ? scheme.primaryContainer.withValues(alpha: 0.35)
          : null,
      child: InkWell(
        onTap: onPeek,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        Text(
                          '$index. ${item.word}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (item.partOfSpeech.isNotEmpty)
                          Text(
                            item.partOfSpeech,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.primary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        Text(
                          item.ipa,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilterChip(
                    key: ValueKey('learned_${item.id}'),
                    label: Text(isLearned ? 'Đã thuộc' : 'Đánh dấu'),
                    selected: isLearned,
                    onSelected: (_) => onToggleLearned(),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (hideMeaning)
                Text(
                  'Chạm vào thẻ để xem nghĩa và ví dụ...',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                )
              else ...[
                Text(
                  item.meaningVi,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.example,
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (item.exampleVi.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          item.exampleVi,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

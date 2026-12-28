import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../data/models/material_models.dart';
import '../providers/materials_provider.dart';
import '../widgets/grammar_detail_view.dart';
import '../widgets/listening_detail_view.dart';
import '../widgets/speaking_detail_view.dart';
import '../widgets/vocab_detail_view.dart';
import '../widgets/writing_detail_view.dart';

/// M2 - Chi tiết tài liệu B1. M4 mở màn này qua `AppRoutes.materialDetail(id)`.
class MaterialDetailScreen extends StatefulWidget {
  const MaterialDetailScreen({super.key, required this.materialId});

  final String materialId;

  @override
  State<MaterialDetailScreen> createState() => _MaterialDetailScreenState();
}

class _MaterialDetailScreenState extends State<MaterialDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<MaterialsProvider>().load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MaterialsProvider>();
    final catalog = provider.catalog;

    if (catalog == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chi tiết tài liệu')),
        body: provider.error != null
            ? ErrorView(
                message: provider.error!,
                onRetry: () => provider.load(force: true),
              )
            : const LoadingView(),
      );
    }

    final material = catalog.byId(widget.materialId);
    if (material == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chi tiết tài liệu')),
        body: ErrorView(
          message: 'Không tìm thấy tài liệu ${widget.materialId}.',
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isFav = provider.isFavorite(material.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(material.kind.labelVi),
        actions: [
          IconButton(
            key: const ValueKey('detail_favorite_btn'),
            onPressed: () => provider.toggleFavorite(material.id),
            tooltip: isFav ? 'Bỏ yêu thích' : 'Lưu yêu thích',
            icon: Icon(
              isFav ? Icons.favorite : Icons.favorite_border,
              color: isFav ? scheme.error : null,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Chip(label: Text(material.skill.labelVi)),
              Chip(label: Text(material.contentBadgeLabel)),
              Chip(label: Text('~${material.estimatedMinutes} phút')),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            material.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            material.topic,
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            material.summary,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          _buildContent(material, provider),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    material.sourceNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(B1Material material, MaterialsProvider provider) {
    switch (material.kind) {
      case MaterialKind.vocabulary:
        return VocabDetailView(
          items: material.vocabItems,
          learnedVocabIds: provider.learnedVocabIds,
          onToggleLearned: provider.toggleVocabLearned,
        );
      case MaterialKind.grammar:
        return GrammarDetailView(points: material.grammarPoints);
      case MaterialKind.listening:
        return ListeningDetailView(sections: material.strategySections);
      case MaterialKind.writing:
        final guide = material.writingGuide;
        if (guide == null) return const SizedBox.shrink();
        return WritingDetailView(guide: guide);
      case MaterialKind.speaking:
        final guide = material.speakingGuide;
        if (guide == null) return const SizedBox.shrink();
        return SpeakingDetailView(guide: guide);
    }
  }
}

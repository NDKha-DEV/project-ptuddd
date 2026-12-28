import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../data/models/material_models.dart';
import '../providers/materials_provider.dart';
import '../widgets/material_card.dart';
import 'material_detail_screen.dart';

/// M2 - Kho tài liệu B1: tìm kiếm, lọc theo kỹ năng và lưu yêu thích offline.
class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({super.key});

  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<MaterialsProvider>().load(),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openMaterial(String id) {
    if (GoRouter.maybeOf(context) != null) {
      context.push(AppRoutes.materialDetail(id));
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MaterialDetailScreen(materialId: id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MaterialsProvider>();
    final catalog = provider.catalog;

    if (_searchController.text != provider.searchQuery) {
      _searchController.value = TextEditingValue(
        text: provider.searchQuery,
        selection: TextSelection.collapsed(offset: provider.searchQuery.length),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài liệu B1'),
      ),
      body: catalog == null
          ? provider.error != null
                ? ErrorView(
                    message: provider.error!,
                    onRetry: () => provider.load(force: true),
                  )
                : const LoadingView()
          : _MaterialsBody(
              provider: provider,
              totalCount: catalog.materials.length,
              searchController: _searchController,
              onOpenMaterial: _openMaterial,
            ),
    );
  }
}

class _MaterialsBody extends StatelessWidget {
  const _MaterialsBody({
    required this.provider,
    required this.totalCount,
    required this.searchController,
    required this.onOpenMaterial,
  });

  final MaterialsProvider provider;
  final int totalCount;
  final TextEditingController searchController;
  final ValueChanged<String> onOpenMaterial;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = provider.filteredMaterials;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          key: const ValueKey('m2_search_field'),
          controller: searchController,
          onChanged: provider.setSearchQuery,
          decoration: InputDecoration(
            hintText: 'Tìm tài liệu, từ vựng, chủ đề B1...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: provider.searchQuery.isNotEmpty
                ? IconButton(
                    tooltip: 'Xóa tìm kiếm',
                    onPressed: () {
                      searchController.clear();
                      provider.setSearchQuery('');
                    },
                    icon: const Icon(Icons.clear),
                  )
                : null,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Tất cả'),
              selected: provider.selectedSkill == null,
              onSelected: (_) => provider.setSelectedSkill(null),
            ),
            for (final skill in MaterialSkill.values)
              ChoiceChip(
                label: Text(skill.labelVi),
                selected: provider.selectedSkill == skill,
                onSelected: (_) => provider.setSelectedSkill(
                  provider.selectedSkill == skill ? null : skill,
                ),
              ),
            FilterChip(
              avatar: Icon(
                Icons.favorite,
                size: 16,
                color: provider.onlyFavorites ? scheme.error : null,
              ),
              label: Text(
                provider.favoriteIds.isEmpty
                    ? 'Yêu thích'
                    : 'Yêu thích (${provider.favoriteIds.length})',
              ),
              selected: provider.onlyFavorites,
              onSelected: provider.setOnlyFavorites,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                  B1Material.defaultSourceNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Hiển thị ${items.length}/$totalCount tài liệu',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (provider.searchQuery.isNotEmpty ||
                provider.selectedSkill != null ||
                provider.onlyFavorites)
              TextButton(
                onPressed: () {
                  searchController.clear();
                  provider.clearFilters();
                },
                child: const Text('Xóa bộ lọc'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        if (items.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.search_off,
                    size: 40,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Không tìm thấy tài liệu phù hợp.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () {
                      searchController.clear();
                      provider.clearFilters();
                    },
                    child: const Text('Hiện tất cả tài liệu'),
                  ),
                ],
              ),
            ),
          )
        else
          for (final material in items)
            MaterialCard(
              material: material,
              isFavorite: provider.isFavorite(material.id),
              learnedCount: provider.learnedCountFor(material),
              onTap: () => onOpenMaterial(material.id),
              onToggleFavorite: () => provider.toggleFavorite(material.id),
            ),
      ],
    );
  }
}

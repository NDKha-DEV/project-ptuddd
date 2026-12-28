import '../data/models/material_models.dart';

/// Danh mục tài liệu B1 dùng cho tìm kiếm, lọc theo kỹ năng và tra cứu theo ID.
class MaterialCatalog {
  MaterialCatalog(this.materials) {
    for (final material in materials) {
      _byId[material.id] = material;
    }
  }

  final List<B1Material> materials;
  final Map<String, B1Material> _byId = {};

  B1Material? byId(String id) => _byId[id];

  /// Lọc tài liệu theo kỹ năng, từ khóa tìm kiếm và trạng thái yêu thích.
  List<B1Material> filter({
    String query = '',
    MaterialSkill? skill,
    bool onlyFavorites = false,
    Set<String> favoriteIds = const {},
  }) {
    return [
      for (final material in materials)
        if ((skill == null || material.skill == skill) &&
            (!onlyFavorites || favoriteIds.contains(material.id)) &&
            material.matchesQuery(query))
          material,
    ];
  }

  /// Tổng số từ vựng có trong toàn bộ kho tài liệu.
  int get totalVocabCount =>
      materials.fold(0, (sum, m) => sum + m.vocabItems.length);

  /// Số từ đã thuộc trong một tài liệu từ vựng.
  int learnedCountFor(B1Material material, Set<String> learnedVocabIds) {
    var count = 0;
    for (final item in material.vocabItems) {
      if (learnedVocabIds.contains(item.id)) count++;
    }
    return count;
  }
}

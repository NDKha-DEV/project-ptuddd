import 'package:flutter/foundation.dart';

import '../../data/models/material_models.dart';
import '../../data/repositories/materials_repository.dart';
import '../../domain/material_catalog.dart';

/// Quản lý danh mục tài liệu B1, tìm kiếm, lọc kỹ năng, yêu thích và tiến độ từ vựng.
class MaterialsProvider extends ChangeNotifier {
  MaterialsProvider({MaterialsRepository? repository})
    : _repository = repository ?? MaterialsRepository();

  final MaterialsRepository _repository;

  MaterialCatalog? _catalog;
  bool _isLoading = false;
  String? _error;

  String _searchQuery = '';
  MaterialSkill? _selectedSkill;
  bool _onlyFavorites = false;

  Set<String> _favoriteIds = {};
  Set<String> _learnedVocabIds = {};

  MaterialCatalog? get catalog => _catalog;
  bool get isLoading => _isLoading;
  String? get error => _error;

  String get searchQuery => _searchQuery;
  MaterialSkill? get selectedSkill => _selectedSkill;
  bool get onlyFavorites => _onlyFavorites;

  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  Set<String> get learnedVocabIds => Set.unmodifiable(_learnedVocabIds);

  List<B1Material> get filteredMaterials {
    final catalog = _catalog;
    if (catalog == null) return const [];
    return catalog.filter(
      query: _searchQuery,
      skill: _selectedSkill,
      onlyFavorites: _onlyFavorites,
      favoriteIds: _favoriteIds,
    );
  }

  bool isFavorite(String materialId) => _favoriteIds.contains(materialId);

  bool isVocabLearned(String vocabId) => _learnedVocabIds.contains(vocabId);

  int learnedCountFor(B1Material material) {
    return _catalog?.learnedCountFor(material, _learnedVocabIds) ?? 0;
  }

  Future<void> load({bool force = false}) async {
    if (_isLoading || (_catalog != null && !force)) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final materials = await _repository.loadMaterials();
      final favorites = await _repository.loadFavoriteIds();
      final learned = await _repository.loadLearnedVocabIds();
      _catalog = MaterialCatalog(materials);
      _favoriteIds = favorites;
      _learnedVocabIds = learned;
    } catch (e) {
      debugPrint('M2 load materials failed: $e');
      _error = 'Không tải được kho tài liệu B1. Vui lòng thử lại.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    notifyListeners();
  }

  void setSelectedSkill(MaterialSkill? skill) {
    if (_selectedSkill == skill) return;
    _selectedSkill = skill;
    notifyListeners();
  }

  void setOnlyFavorites(bool value) {
    if (_onlyFavorites == value) return;
    _onlyFavorites = value;
    notifyListeners();
  }

  void clearFilters() {
    if (_searchQuery.isEmpty && _selectedSkill == null && !_onlyFavorites) {
      return;
    }
    _searchQuery = '';
    _selectedSkill = null;
    _onlyFavorites = false;
    notifyListeners();
  }

  Future<void> toggleFavorite(String materialId) async {
    final next = Set<String>.from(_favoriteIds);
    if (!next.add(materialId)) {
      next.remove(materialId);
    }
    _favoriteIds = next;
    notifyListeners();
    await _repository.saveFavoriteIds(_favoriteIds);
  }

  Future<void> toggleVocabLearned(String vocabId) async {
    final next = Set<String>.from(_learnedVocabIds);
    if (!next.add(vocabId)) {
      next.remove(vocabId);
    }
    _learnedVocabIds = next;
    notifyListeners();
    await _repository.saveLearnedVocabIds(_learnedVocabIds);
  }
}

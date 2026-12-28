import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/material_models.dart';

typedef MaterialAssetLoader = Future<String> Function(String path);

/// Đọc tài liệu B1 offline trong `assets/data/m2/` và lưu trạng thái học qua `SharedPreferences`.
class MaterialsRepository {
  MaterialsRepository({
    MaterialAssetLoader? loader,
    SharedPreferences? prefs,
  }) : _loader = loader ?? rootBundle.loadString {
    _prefs = prefs;
  }

  static const materialAssets = [
    'assets/data/m2/mat_vocab_01.json',
    'assets/data/m2/mat_vocab_02.json',
    'assets/data/m2/mat_grammar_01.json',
    'assets/data/m2/mat_listen_01.json',
    'assets/data/m2/mat_write_01.json',
    'assets/data/m2/mat_speak_01.json',
  ];

  static const favoritesKey = 'm2_favorite_materials';
  static const learnedVocabKey = 'm2_learned_vocab_ids';

  final MaterialAssetLoader _loader;
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _store async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<List<B1Material>> loadMaterials() async {
    final materials = <B1Material>[];
    for (final path in materialAssets) {
      final raw = await _loader(path);
      materials.add(
        B1Material.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map)),
      );
    }
    return materials;
  }

  Future<Set<String>> loadFavoriteIds() async {
    final list = (await _store).getStringList(favoritesKey) ?? const [];
    return Set<String>.from(list);
  }

  Future<void> saveFavoriteIds(Set<String> ids) async {
    final sorted = ids.toList()..sort();
    await (await _store).setStringList(favoritesKey, sorted);
  }

  Future<Set<String>> loadLearnedVocabIds() async {
    final list = (await _store).getStringList(learnedVocabKey) ?? const [];
    return Set<String>.from(list);
  }

  Future<void> saveLearnedVocabIds(Set<String> ids) async {
    final sorted = ids.toList()..sort();
    await (await _store).setStringList(learnedVocabKey, sorted);
  }
}

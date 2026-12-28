import 'package:flutter_test/flutter_test.dart';
import 'package:tlu_b1_daily/features/b1_materials/data/models/material_models.dart';
import 'package:tlu_b1_daily/features/b1_materials/data/repositories/materials_repository.dart';
import 'package:tlu_b1_daily/features/b1_materials/domain/material_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MaterialCatalog catalog;

  setUpAll(() async {
    final materials = await MaterialsRepository().loadMaterials();
    catalog = MaterialCatalog(materials);
  });

  test('tra cứu byId trả về đúng tài liệu hoặc null', () {
    expect(catalog.byId('mat_vocab_01')?.title, contains('Sinh hoạt'));
    expect(catalog.byId('mat_speak_01')?.skill, MaterialSkill.speaking);
    expect(catalog.byId('khong_ton_tai'), isNull);
    expect(catalog.totalVocabCount, 60);
  });

  test('lọc theo từng kỹ năng trả về đúng tài liệu', () {
    expect(
      catalog.filter(skill: MaterialSkill.vocabulary).map((m) => m.id),
      ['mat_vocab_01', 'mat_vocab_02'],
    );
    expect(
      catalog.filter(skill: MaterialSkill.reading).map((m) => m.id),
      ['mat_grammar_01'],
    );
    expect(
      catalog.filter(skill: MaterialSkill.listening).map((m) => m.id),
      ['mat_listen_01'],
    );
    expect(
      catalog.filter(skill: MaterialSkill.writing).map((m) => m.id),
      ['mat_write_01'],
    );
    expect(
      catalog.filter(skill: MaterialSkill.speaking).map((m) => m.id),
      ['mat_speak_01'],
    );
  });

  test('tìm kiếm theo tiêu đề, từ vựng và kết hợp lọc yêu thích', () {
    expect(
      catalog.filter(query: 'Hà Nội').map((m) => m.id),
      ['mat_vocab_02'],
    );
    expect(
      catalog.filter(query: 'dormitory').map((m) => m.id),
      ['mat_vocab_01'],
    );
    expect(
      catalog.filter(query: 'mệnh đề quan hệ').map((m) => m.id),
      ['mat_grammar_01'],
    );
    expect(
      catalog.filter(
        skill: MaterialSkill.vocabulary,
        onlyFavorites: true,
        favoriteIds: {'mat_vocab_02', 'mat_write_01'},
      ).map((m) => m.id),
      ['mat_vocab_02'],
    );
  });

  test('đếm số từ đã thuộc theo từng bộ từ vựng', () {
    final vocab1 = catalog.byId('mat_vocab_01')!;
    expect(catalog.learnedCountFor(vocab1, {'v01_01', 'v01_02', 'v02_01'}), 2);
  });
}

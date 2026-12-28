import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tlu_b1_daily/features/b1_materials/data/models/material_models.dart';
import 'package:tlu_b1_daily/features/b1_materials/data/repositories/materials_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('đọc dữ liệu offline từ assets/data/m2/ đủ 6 ID khớp với M4', () async {
    final repo = MaterialsRepository();
    final materials = await repo.loadMaterials();

    expect(materials.map((m) => m.id).toList(), [
      'mat_vocab_01',
      'mat_vocab_02',
      'mat_grammar_01',
      'mat_listen_01',
      'mat_write_01',
      'mat_speak_01',
    ]);

    final byId = {for (final m in materials) m.id: m};
    expect(
      byId['mat_vocab_01']!.title,
      'Từ vựng chủ đề Sinh hoạt & Học tập B1',
    );
    expect(byId['mat_vocab_01']!.skill, MaterialSkill.vocabulary);

    expect(
      byId['mat_vocab_02']!.title,
      'Từ vựng chủ đề Du lịch & Giao tiếp Hà Nội',
    );
    expect(byId['mat_vocab_02']!.skill, MaterialSkill.vocabulary);

    expect(
      byId['mat_grammar_01']!.title,
      'Ngữ pháp cốt lõi: Thì & Mệnh đề quan hệ B1',
    );
    expect(byId['mat_grammar_01']!.skill, MaterialSkill.reading);

    expect(
      byId['mat_listen_01']!.title,
      'Chiến lược nghe hiểu hội thoại & thông báo ngắn B1',
    );
    expect(byId['mat_listen_01']!.skill, MaterialSkill.listening);

    expect(
      byId['mat_write_01']!.title,
      'Mẫu câu & bố cục viết Email/Thư B1 Thủy Lợi',
    );
    expect(byId['mat_write_01']!.skill, MaterialSkill.writing);

    expect(
      byId['mat_speak_01']!.title,
      'Dàn ý trả lời Nói Part 1–3 chủ đề quen thuộc',
    );
    expect(byId['mat_speak_01']!.skill, MaterialSkill.speaking);
  });

  test('kiểm tra đủ nội dung chi tiết cho 6 tài liệu B1', () async {
    final repo = MaterialsRepository();
    final materials = await repo.loadMaterials();
    final byId = {for (final m in materials) m.id: m};

    for (final m in materials) {
      expect(m.sourceNote, 'Tài liệu tham khảo do nhóm biên soạn');
    }

    for (final vocabId in ['mat_vocab_01', 'mat_vocab_02']) {
      final items = byId[vocabId]!.vocabItems;
      expect(items.length, 30);
      for (final item in items) {
        expect(item.id, isNotEmpty);
        expect(item.word, isNotEmpty);
        expect(item.ipa, startsWith('/'));
        expect(item.meaningVi, isNotEmpty);
        expect(item.example, isNotEmpty);
      }
    }

    final grammar = byId['mat_grammar_01']!;
    expect(grammar.grammarPoints.length, greaterThanOrEqualTo(5));
    expect(
      grammar.grammarPoints.any((g) => g.title.contains('Mệnh đề quan hệ')),
      isTrue,
    );

    final listening = byId['mat_listen_01']!;
    expect(listening.strategySections.length, greaterThanOrEqualTo(3));

    final writing = byId['mat_write_01']!.writingGuide!;
    expect(writing.layouts.length, greaterThanOrEqualTo(2));
    expect(writing.phraseGroups, isNotEmpty);
    expect(writing.sampleEssays.length, 2);

    final speaking = byId['mat_speak_01']!.speakingGuide!;
    expect(speaking.outlines.length, 3);
    expect(speaking.phraseGroups, isNotEmpty);
  });

  test('file JSON lỗi thì ném FormatException', () async {
    final repo = MaterialsRepository(loader: (_) async => '{invalid json');
    expect(repo.loadMaterials(), throwsFormatException);
  });

  test('lưu và đọc yêu thích cùng từ đã thuộc qua SharedPreferences', () async {
    final repo = MaterialsRepository();
    await repo.saveFavoriteIds({'mat_vocab_01', 'mat_write_01'});
    await repo.saveLearnedVocabIds({'v01_01', 'v02_05'});

    expect(await repo.loadFavoriteIds(), {'mat_vocab_01', 'mat_write_01'});
    expect(await repo.loadLearnedVocabIds(), {'v01_01', 'v02_05'});
  });
}

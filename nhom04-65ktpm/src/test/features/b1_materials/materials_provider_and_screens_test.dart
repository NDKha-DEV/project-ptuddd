import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tlu_b1_daily/features/b1_materials/data/models/material_models.dart';
import 'package:tlu_b1_daily/features/b1_materials/presentation/providers/materials_provider.dart';
import 'package:tlu_b1_daily/features/b1_materials/presentation/screens/material_detail_screen.dart';
import 'package:tlu_b1_daily/features/b1_materials/presentation/screens/materials_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('MaterialsProvider lọc, tìm kiếm và lưu yêu thích / từ đã thuộc', () async {
    final provider = MaterialsProvider();
    await provider.load();

    expect(provider.catalog?.materials.length, 6);
    expect(provider.filteredMaterials.length, 6);

    provider.setSelectedSkill(MaterialSkill.writing);
    expect(provider.filteredMaterials.map((m) => m.id), ['mat_write_01']);

    provider.setSelectedSkill(null);
    provider.setSearchQuery('itinerary');
    expect(provider.filteredMaterials.map((m) => m.id), ['mat_vocab_02']);

    provider.clearFilters();
    await provider.toggleFavorite('mat_grammar_01');
    expect(provider.isFavorite('mat_grammar_01'), isTrue);

    await provider.toggleVocabLearned('v01_01');
    expect(provider.isVocabLearned('v01_01'), isTrue);

    final reloaded = MaterialsProvider();
    await reloaded.load();
    expect(reloaded.isFavorite('mat_grammar_01'), isTrue);
    expect(reloaded.isVocabLearned('v01_01'), isTrue);
  });

  testWidgets('MaterialsScreen hiển thị đủ 6 tài liệu, tìm kiếm, lọc và yêu thích', (
    tester,
  ) async {
    final provider = MaterialsProvider();
    await tester.runAsync(() => provider.load());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: MaterialsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hiển thị 6/6 tài liệu'), findsOneWidget);
    expect(find.text('Tài liệu tham khảo do nhóm biên soạn'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Nghe'));
    await tester.pumpAndSettle();
    expect(find.text('Hiển thị 1/6 tài liệu'), findsOneWidget);
    expect(
      find.text('Chiến lược nghe hiểu hội thoại & thông báo ngắn B1'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Tất cả'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('m2_search_field')),
      'Email/Thư',
    );
    await tester.pumpAndSettle();
    expect(find.text('Hiển thị 1/6 tài liệu'), findsOneWidget);
    expect(
      find.text('Mẫu câu & bố cục viết Email/Thư B1 Thủy Lợi'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('fav_mat_write_01')));
    await tester.pumpAndSettle();
    expect(provider.isFavorite('mat_write_01'), isTrue);

    await tester.tap(find.text('Xóa bộ lọc'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Yêu thích (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Hiển thị 1/6 tài liệu'), findsOneWidget);
  });

  testWidgets('MaterialDetailScreen hiển thị từ vựng, đánh dấu đã thuộc và bài viết mẫu', (
    tester,
  ) async {
    final provider = MaterialsProvider();
    await tester.runAsync(() => provider.load());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: MaterialDetailScreen(materialId: 'mat_vocab_01'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 / 30 từ đã thuộc'), findsOneWidget);
    expect(find.text('1. assignment'), findsOneWidget);
    expect(find.text('/əˈsaɪn.mənt/'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('learned_v01_01')));
    await tester.pumpAndSettle();
    expect(find.text('1 / 30 từ đã thuộc'), findsOneWidget);
    expect(provider.isVocabLearned('v01_01'), isTrue);

    for (final caseData in [
      ('mat_grammar_01', '1. Hiện tại đơn & Hiện tại tiếp diễn'),
      ('mat_listen_01', '1. Chuẩn bị 15 giây trước khi băng chạy'),
      ('mat_write_01', 'Bài mẫu tham khảo (2)'),
      ('mat_speak_01', 'Dàn ý trả lời theo từng phần'),
    ]) {
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(
            home: MaterialDetailScreen(materialId: caseData.$1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(caseData.$2), findsOneWidget);
    }
  });
}

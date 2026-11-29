import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tlu_b1_daily/features/auth/presentation/providers/auth_provider.dart';
import 'package:tlu_b1_daily/features/profile/data/repositories/profile_repository.dart';
import 'package:tlu_b1_daily/features/profile/presentation/providers/profile_provider.dart';
import 'package:tlu_b1_daily/features/profile/presentation/screens/profile_screen.dart';

void main() {
  Widget buildSubject(ProfileProvider provider) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(
          value: AuthProvider(supabaseReady: false),
        ),
        ChangeNotifierProvider.value(value: provider),
      ],
      child: const MaterialApp(home: ProfileScreen()),
    );
  }

  Future<ProfileProvider> signedInProvider(
    _FakeProfileTable table, {
    String uid = 'user-1',
  }) async {
    final provider = ProfileProvider(
      profileRepository: ProfileRepository(
        profileTable: table,
        currentUserId: () => uid,
      ),
    );
    await provider.syncUid(uid);
    return provider;
  }

  Future<void> enterEditMode(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('profile-edit-button')));
    await tester.pumpAndSettle();
  }

  group('ProfileScreen', () {
    testWidgets('hiển thị dữ liệu từ ProfileProvider', (tester) async {
      final table = _FakeProfileTable(row: _profileRow());
      final provider = await signedInProvider(table);

      await tester.pumpWidget(buildSubject(provider));
      await tester.pumpAndSettle();

      expect(find.text('Nguyễn Ngọc Thành An'), findsOneWidget);
      expect(find.text('65KTPM01'), findsOneWidget);
      expect(find.text('2026-12-20'), findsOneWidget);
      expect(find.text('A2'), findsOneWidget);
      expect(find.text('30 phút'), findsOneWidget);
    });

    testWidgets('hiển thị loading khi chưa có profile', (tester) async {
      final provider = _LoadingProfileProvider();

      await tester.pumpWidget(buildSubject(provider));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Chỉnh sửa hồ sơ'), findsNothing);
    });

    testWidgets('hiển thị lỗi và retry', (tester) async {
      final table = _FakeProfileTable(
        row: _profileRow(),
        selectError: StateError('Lỗi mạng giả lập'),
      );
      final provider = await signedInProvider(table);

      await tester.pumpWidget(buildSubject(provider));
      await tester.pumpAndSettle();

      expect(find.text('Không thể tải hồ sơ: Lỗi mạng giả lập'), findsOneWidget);
      expect(find.text('Thử lại'), findsOneWidget);

      table.selectError = null;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();

      expect(find.text('Nguyễn Ngọc Thành An'), findsOneWidget);
    });

    testWidgets('validate daily goal trước khi lưu', (tester) async {
      final table = _FakeProfileTable(row: _profileRow());
      final provider = await signedInProvider(table);

      await tester.pumpWidget(buildSubject(provider));
      await tester.pumpAndSettle();
      await enterEditMode(tester);

      await tester.enterText(
        find.byKey(const Key('profile-daily-goal-field')),
        '',
      );
      await tester.tap(find.byKey(const Key('profile-save-button')));
      await tester.pumpAndSettle();

      expect(find.text('Nhập số phút dương.'), findsOneWidget);
      expect(table.updateCalls, isEmpty);
    });

    testWidgets('chỉ gửi field thay đổi và gửi null khi xóa field nullable', (
      tester,
    ) async {
      final table = _FakeProfileTable(row: _profileRow());
      final provider = await signedInProvider(table);

      await tester.pumpWidget(buildSubject(provider));
      await tester.pumpAndSettle();
      await enterEditMode(tester);

      await tester.enterText(
        find.byKey(const Key('profile-full-name-field')),
        'Nguyễn Văn A',
      );
      await tester.tap(find.byKey(const Key('clear-student-class')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-save-button')));
      await tester.pumpAndSettle();

      expect(table.updateCalls, hasLength(1));
      expect(table.updateCalls.single, {
        'full_name': 'Nguyễn Văn A',
        'student_class': null,
      });
      expect(find.text('Đã lưu hồ sơ.'), findsOneWidget);
      expect(find.byKey(const Key('profile-full-name-field')), findsNothing);
    });

    testWidgets('mở date picker và có thể xóa ngày thi', (tester) async {
      final table = _FakeProfileTable(row: _profileRow());
      final provider = await signedInProvider(table);

      await tester.pumpWidget(buildSubject(provider));
      await tester.pumpAndSettle();
      await enterEditMode(tester);

      await tester.tap(find.byKey(const Key('pick-exam-date')));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.byType(TextButton),
        ).last,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('clear-exam-date')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-save-button')));
      await tester.pumpAndSettle();

      expect(table.updateCalls, hasLength(1));
      expect(table.updateCalls.single, {'exam_date': null});
    });

    testWidgets('giữ form và hiển thị lỗi khi lưu thất bại', (tester) async {
      final table = _FakeProfileTable(
        row: _profileRow(),
        updateError: StateError('Lưu thất bại giả lập'),
      );
      final provider = await signedInProvider(table);

      await tester.pumpWidget(buildSubject(provider));
      await tester.pumpAndSettle();
      await enterEditMode(tester);

      await tester.enterText(
        find.byKey(const Key('profile-full-name-field')),
        'Tên mới',
      );
      await tester.tap(find.byKey(const Key('profile-save-button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Không thể cập nhật hồ sơ: Lưu thất bại giả lập'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('profile-full-name-field')), findsOneWidget);
    });

    testWidgets('đổi uid hoặc logout không giữ lại profile cũ', (tester) async {
      final table = _FakeProfileTable(row: _profileRow());
      final provider = await signedInProvider(table);

      await tester.pumpWidget(buildSubject(provider));
      await tester.pumpAndSettle();
      await enterEditMode(tester);
      expect(find.byKey(const Key('profile-full-name-field')), findsOneWidget);

      await provider.syncUid(null);
      await tester.pumpAndSettle();

      expect(find.text('Không có phiên đăng nhập.'), findsOneWidget);
      expect(find.text('Nguyễn Ngọc Thành An'), findsNothing);
      expect(find.byKey(const Key('profile-full-name-field')), findsNothing);
    });
  });
}

Map<String, dynamic> _profileRow() {
  return {
    'id': 'user-1',
    'full_name': 'Nguyễn Ngọc Thành An',
    'student_class': '65KTPM01',
    'exam_date': '2026-12-20',
    'current_level': 'A2',
    'daily_goal_minutes': 30,
    'created_at': '2026-11-29T00:00:00Z',
    'updated_at': '2026-11-29T00:00:00Z',
  };
}

class _FakeProfileTable implements ProfileTable {
  _FakeProfileTable({Map<String, dynamic>? row, this.selectError, this.updateError})
    : _row = row == null ? null : Map<String, dynamic>.from(row);

  Map<String, dynamic>? _row;
  Object? selectError;
  Object? updateError;
  final List<Map<String, dynamic>> updateCalls = [];
  int insertCalls = 0;

  @override
  Future<Map<String, dynamic>?> select(String id) async {
    if (selectError != null) throw selectError!;
    return _row == null ? null : Map<String, dynamic>.from(_row!);
  }

  @override
  Future<void> insert(String id) async {
    insertCalls++;
    _row = {'id': id};
  }

  @override
  Future<void> update(String id, Map<String, dynamic> values) async {
    updateCalls.add(Map<String, dynamic>.from(values));
    if (updateError != null) throw updateError!;
    _row = <String, dynamic>{...?_row, ...values};
  }
}

class _LoadingProfileProvider extends ProfileProvider {
  _LoadingProfileProvider()
    : super(
        profileRepository: ProfileRepository(
          profileTable: _FakeProfileTable(),
          currentUserId: () => null,
        ),
      );

  @override
  bool get isLoading => true;
}

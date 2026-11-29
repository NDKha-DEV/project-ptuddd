import 'package:flutter_test/flutter_test.dart';

import 'package:tlu_b1_daily/features/profile/data/repositories/profile_repository.dart';

class FakeProfileTable implements ProfileTable {
  FakeProfileTable(this.expectedId);

  final String expectedId;
  Map<String, dynamic>? row;
  int selectCalls = 0;
  int insertCalls = 0;
  final List<Map<String, dynamic>> updateCalls = [];
  Object? selectError;

  @override
  Future<Map<String, dynamic>?> select(String id) async {
    _checkId(id);
    selectCalls++;
    if (selectError != null) throw selectError!;
    return row == null ? null : Map<String, dynamic>.from(row!);
  }

  @override
  Future<void> insert(String id) async {
    _checkId(id);
    insertCalls++;
    row ??= <String, dynamic>{
      'id': id,
      'full_name': null,
      'student_class': null,
      'exam_date': null,
      'current_level': null,
      'daily_goal_minutes': 30,
      'created_at': '2026-11-29T08:00:00Z',
      'updated_at': '2026-11-29T08:00:00Z',
    };
  }

  @override
  Future<void> update(String id, Map<String, dynamic> values) async {
    _checkId(id);
    updateCalls.add(Map<String, dynamic>.from(values));
    row = <String, dynamic>{...?row, ...values};
  }

  void _checkId(String id) {
    if (id != expectedId) throw StateError('Sai user: $id');
  }
}

void main() {
  const uid = 'auth-user-01';
  late FakeProfileTable table;
  late ProfileRepository repository;

  setUp(() {
    table = FakeProfileTable(uid);
    repository = ProfileRepository(
      profileTable: table,
      currentUserId: () => uid,
    );
  });

  test('fetchProfile đọc đúng user hiện tại và trả null khi chưa có row', () async {
    expect(await repository.fetchProfile(), isNull);
    expect(table.selectCalls, 1);

    await expectLater(
      repository.fetchProfile(userId: 'other-user'),
      throwsA(isA<StateError>()),
    );
  });

  test('loadOrCreateProfile tạo profile một lần và không ghi đè row có sẵn', () async {
    table.row = <String, dynamic>{
      'id': uid,
      'full_name': 'Tên cũ',
      'student_class': 'B1-01',
      'exam_date': '2026-12-20',
      'current_level': 'B1',
      'daily_goal_minutes': 45,
    };

    final loaded = await repository.loadOrCreateProfile();

    expect(loaded.fullName, 'Tên cũ');
    expect(loaded.studentClass, 'B1-01');
    expect(loaded.dailyGoalMinutes, 45);
    expect(table.insertCalls, 0);

    table.row = null;
    final created = await repository.loadOrCreateProfile();
    final second = await repository.loadOrCreateProfile();

    expect(created.id, uid);
    expect(created.dailyGoalMinutes, 30);
    expect(second.fullName, created.fullName);
    expect(table.insertCalls, 1);
  });

  test('updateProfile chỉ gửi field được yêu cầu theo tên cột DB', () async {
    table.row = <String, dynamic>{
      'id': uid,
      'full_name': 'Tên cũ',
      'student_class': 'B1-01',
      'exam_date': '2026-12-20',
      'current_level': null,
      'daily_goal_minutes': 30,
    };

    final updated = await repository.updateProfile(<String, dynamic>{
      'fullName': 'Tên mới',
      'examDate': DateTime(2026, 12, 25),
      'dailyGoalMinutes': 45,
    });

    expect(table.updateCalls, hasLength(1));
    expect(table.updateCalls.single, {
      'full_name': 'Tên mới',
      'exam_date': '2026-12-25',
      'daily_goal_minutes': 45,
    });
    expect(table.updateCalls.single.containsKey('student_class'), isFalse);
    expect(table.updateCalls.single.containsKey('current_level'), isFalse);
    expect(updated.fullName, 'Tên mới');
    expect(updated.studentClass, 'B1-01');
    expect(updated.dailyGoalMinutes, 45);
  });

  test('updateProfile hỗ trợ xóa field nullable và chặn field không hợp lệ', () async {
    table.row = <String, dynamic>{
      'id': uid,
      'full_name': 'Tên cũ',
      'daily_goal_minutes': 30,
    };
    await repository.updateProfile(<String, dynamic>{'fullName': null});
    expect(table.updateCalls.single, {'full_name': null});

    expect(
      () => repository.updateProfile(<String, dynamic>{'email': 'x@y.z'}),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      () => repository.updateProfile(
        <String, dynamic>{'dailyGoalMinutes': 0},
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(table.updateCalls, hasLength(1));
  });

  test('lỗi Supabase được ném ra để Provider xử lý', () async {
    table.selectError = StateError('Chưa cấu hình Supabase.');
    await expectLater(
      repository.fetchProfile(),
      throwsA(isA<StateError>().having(
        (e) => e.message,
        'message',
        'Chưa cấu hình Supabase.',
      )),
    );
  });
}

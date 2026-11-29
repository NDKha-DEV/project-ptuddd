import 'package:flutter_test/flutter_test.dart';

import 'package:tlu_b1_daily/features/profile/data/repositories/profile_repository.dart';
import 'package:tlu_b1_daily/features/profile/presentation/providers/profile_provider.dart';

class _FakeTable implements ProfileTable {
  _FakeTable(this.id);

  final String id;
  Map<String, dynamic>? row;
  Object? error;

  @override
  Future<Map<String, dynamic>?> select(String userId) async {
    if (userId != id) throw StateError('Sai user');
    if (error != null) throw error!;
    return row == null ? null : Map<String, dynamic>.from(row!);
  }

  @override
  Future<void> insert(String userId) async {
    if (userId != id) throw StateError('Sai user');
    row ??= <String, dynamic>{
      'id': id,
      'daily_goal_minutes': 30,
      'full_name': null,
      'student_class': null,
      'exam_date': null,
      'current_level': null,
    };
  }

  @override
  Future<void> update(String userId, Map<String, dynamic> values) async {
    if (userId != id) throw StateError('Sai user');
    row = <String, dynamic>{...?row, ...values};
  }
}

void main() {
  const uid = 'profile-user';
  late _FakeTable table;
  late ProfileProvider provider;

  setUp(() {
    table = _FakeTable(uid);
    provider = ProfileProvider(
      profileRepository: ProfileRepository(
        profileTable: table,
        currentUserId: () => uid,
      ),
    );
  });

  test('syncUid tải profile và tạo mặc định khi chưa có', () async {
    expect(provider.profile, isNull);

    await provider.syncUid(uid);

    expect(provider.uid, uid);
    expect(provider.hasProfile, isTrue);
    expect(provider.profile!.dailyGoalMinutes, 30);
    expect(provider.isLoading, isFalse);
    expect(provider.errorMessage, isNull);
  });

  test('refresh cập nhật data và syncUid(null) xóa state', () async {
    table.row = <String, dynamic>{
      'id': uid,
      'full_name': 'Tên cũ',
      'daily_goal_minutes': 30,
    };
    await provider.syncUid(uid);
    expect(provider.profile!.fullName, 'Tên cũ');

    table.row = <String, dynamic>{
      ...table.row!,
      'full_name': 'Tên mới',
    };
    await provider.refresh();
    expect(provider.profile!.fullName, 'Tên mới');

    await provider.syncUid(null);
    expect(provider.uid, isNull);
    expect(provider.profile, isNull);
    expect(provider.errorMessage, isNull);
  });

  test('updateProfile lưu thay đổi và hiển thị lỗi validation', () async {
    await provider.syncUid(uid);

    final updated = await provider.updateProfile(<String, dynamic>{
      'fullName': 'An',
      'dailyGoalMinutes': 60,
    });

    expect(updated, isNotNull);
    expect(provider.profile!.fullName, 'An');
    expect(provider.profile!.dailyGoalMinutes, 60);
    expect(provider.isSaving, isFalse);

    final invalid = await provider.updateProfile(<String, dynamic>{
      'unknownField': 1,
    });
    expect(invalid, isNull);
    expect(provider.errorMessage, contains('Field không hợp lệ'));

    provider.clearError();
    expect(provider.errorMessage, isNull);
  });

  test('lỗi Supabase khi tải được phản ánh vào errorMessage', () async {
    table.error = StateError('Chưa cấu hình Supabase.');

    await provider.syncUid(uid);

    expect(provider.isLoading, isFalse);
    expect(provider.profile, isNull);
    expect(
      provider.errorMessage,
      'Không thể tải hồ sơ: Chưa cấu hình Supabase.',
    );
  });
}

import 'package:flutter_test/flutter_test.dart';

import 'package:tlu_b1_daily/features/profile/data/models/profile_model.dart';

void main() {
  test('fromJson/toJson map đúng các field của public.profiles', () {
    final json = <String, dynamic>{
      'id': 'user-1',
      'full_name': 'Nguyễn Ngọc Thành An',
      'student_class': 'B1-04',
      'exam_date': '2026-12-20',
      'current_level': 'B1',
      'daily_goal_minutes': 45,
      'created_at': '2026-11-29T08:00:00.000Z',
      'updated_at': '2026-11-29T09:30:00.000Z',
    };

    final profile = Profile.fromJson(json);

    expect(profile.id, 'user-1');
    expect(profile.fullName, 'Nguyễn Ngọc Thành An');
    expect(profile.studentClass, 'B1-04');
    expect(profile.examDate, DateTime(2026, 12, 20));
    expect(profile.currentLevel, 'B1');
    expect(profile.dailyGoalMinutes, 45);
    expect(profile.createdAt, DateTime.utc(2026, 11, 29, 8));
    expect(profile.updatedAt, DateTime.utc(2026, 11, 29, 9, 30));
    expect(profile.toJson(), json);
  });

  test('nullable fields và exam_date dạng timestamp được xử lý đúng', () {
    final profile = Profile.fromJson(<String, dynamic>{
      'id': 'user-2',
      'exam_date': '2026-12-20T00:00:00.000Z',
      'daily_goal_minutes': null,
    });

    expect(profile.fullName, isNull);
    expect(profile.studentClass, isNull);
    expect(profile.currentLevel, isNull);
    expect(profile.examDate, DateTime(2026, 12, 20));
    expect(profile.dailyGoalMinutes, Profile.defaultDailyGoalMinutes);
    expect(profile.createdAt, isNull);
    expect(profile.updatedAt, isNull);
    expect(profile.toJson()['exam_date'], '2026-12-20');
    expect(profile.toJson()['full_name'], isNull);
  });

  test('copyWith chỉ thay đổi field được yêu cầu', () {
    const profile = Profile(id: 'user-3');
    final updated = profile.copyWith(fullName: 'An', dailyGoalMinutes: 60);

    expect(updated.id, 'user-3');
    expect(updated.fullName, 'An');
    expect(updated.studentClass, isNull);
    expect(updated.dailyGoalMinutes, 60);
    expect(profile.fullName, isNull);
    expect(profile.dailyGoalMinutes, 30);
  });
}

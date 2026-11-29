import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tlu_b1_daily/features/auth/presentation/providers/auth_provider.dart';
import 'package:tlu_b1_daily/features/profile/data/repositories/profile_repository.dart';
import 'package:tlu_b1_daily/features/profile/presentation/providers/profile_provider.dart';
import 'package:tlu_b1_daily/features/profile/presentation/screens/settings_screen.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget buildSubject(
    ProfileProvider provider,
    AuthProvider auth, {
    VoidCallback? onOpenProfile,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: provider),
      ],
      child: MaterialApp(
        home: SettingsScreen(
          onOpenProfile: onOpenProfile ?? () {},
        ),
      ),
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

  Future<void> enterTimePicker(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('reminder-time-tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reminder-time-tile')));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(TimePickerDialog),
        matching: find.byType(TextButton),
      ).last,
    );
    await tester.pumpAndSettle();
  }

  group('SettingsScreen', () {
    testWidgets('hiển thị email, họ tên và daily goal từ provider', (
      tester,
    ) async {
      final auth = _FakeAuthProvider(email: 'an@example.com');
      final table = _FakeProfileTable(row: _profileRow());
      final provider = await signedInProvider(table);

      await tester.pumpWidget(buildSubject(provider, auth));
      await tester.pumpAndSettle();

      expect(find.text('an@example.com'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('settings-full-name')),
          matching: find.text('Nguyễn Ngọc Thành An'),
        ),
        findsOneWidget,
      );
      expect(find.text('Mục tiêu hiện tại: 30 phút'), findsOneWidget);
    });

    testWidgets('mở Profile UI hiện có qua entry', (tester) async {
      var opened = 0;
      final auth = _FakeAuthProvider();
      final provider = await signedInProvider(_FakeProfileTable(row: _profileRow()));

      await tester.pumpWidget(
        buildSubject(provider, auth, onOpenProfile: () => opened++),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-profile')));
      await tester.pump();

      expect(opened, 1);
    });

    testWidgets('chọn daily goal gọi ProfileProvider và cập nhật UI', (
      tester,
    ) async {
      final auth = _FakeAuthProvider();
      final table = _FakeProfileTable(row: _profileRow());
      final provider = await signedInProvider(table);

      await tester.pumpWidget(buildSubject(provider, auth));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('daily-goal-45')));
      await tester.pumpAndSettle();

      expect(table.updateCalls, [
        {'daily_goal_minutes': 45},
      ]);
      expect(find.text('Mục tiêu hiện tại: 45 phút'), findsOneWidget);
      expect(find.text('Đã lưu mục tiêu học.'), findsOneWidget);
    });

    testWidgets('daily goal ngoài 30/45/60 không bị tự ghi đè', (tester) async {
      final auth = _FakeAuthProvider();
      final table = _FakeProfileTable(
        row: _profileRow(dailyGoalMinutes: 90),
      );
      final provider = await signedInProvider(table);

      await tester.pumpWidget(buildSubject(provider, auth));
      await tester.pumpAndSettle();

      expect(
        find.text('Mục tiêu hiện tại: 90 phút (ngoài lựa chọn)'),
        findsOneWidget,
      );
      expect(table.updateCalls, isEmpty);

      await tester.tap(find.byKey(const Key('daily-goal-60')));
      await tester.pumpAndSettle();
      expect(table.updateCalls, [
        {'daily_goal_minutes': 60},
      ]);
    });

    testWidgets('tải cấu hình nhắc đã lưu theo uid', (tester) async {
      SharedPreferences.setMockInitialValues({
        'm1_reminder_enabled_user-1': true,
        'm1_reminder_time_user-1': '06:30',
      });
      final auth = _FakeAuthProvider();
      final provider = await signedInProvider(_FakeProfileTable(row: _profileRow()));

      await tester.pumpWidget(buildSubject(provider, auth));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Switch>(find.byKey(const Key('reminder-switch'))).value,
        isTrue,
      );
      expect(find.text('06:30'), findsOneWidget);
    });

    testWidgets('bật/tắt nhắc học được lưu local', (tester) async {
      final auth = _FakeAuthProvider();
      final provider = await signedInProvider(_FakeProfileTable(row: _profileRow()));

      await tester.pumpWidget(buildSubject(provider, auth));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reminder-switch')));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('m1_reminder_enabled_user-1'), isTrue);
      expect(
        tester.widget<Switch>(find.byKey(const Key('reminder-switch'))).value,
        isTrue,
      );
    });

    testWidgets('chọn giờ nhắc qua time picker và lưu cấu hình', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'm1_reminder_enabled_user-1': true,
        'm1_reminder_time_user-1': '06:30',
      });
      final auth = _FakeAuthProvider();
      final provider = await signedInProvider(_FakeProfileTable(row: _profileRow()));

      await tester.pumpWidget(buildSubject(provider, auth));
      await tester.pumpAndSettle();
      await enterTimePicker(tester);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('m1_reminder_time_user-1'), '06:30');
    });

    testWidgets('cấu hình nhắc giữ lại sau khi reload widget', (tester) async {
      final auth = _FakeAuthProvider();
      final provider = await signedInProvider(_FakeProfileTable(row: _profileRow()));
      final subject = buildSubject(provider, auth);

      await tester.pumpWidget(subject);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reminder-switch')));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(subject);
      await tester.pumpAndSettle();

      expect(
        tester.widget<Switch>(find.byKey(const Key('reminder-switch'))).value,
        isTrue,
      );
    });

    testWidgets('đổi uid reset cấu hình nhắc và không giữ email cũ', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'm1_reminder_enabled_user-1': true,
        'm1_reminder_time_user-1': '06:30',
      });
      final auth = _FakeAuthProvider(email: 'old@example.com');
      final table = _FakeProfileTable(row: _profileRow());
      final provider = await signedInProvider(table);

      await tester.pumpWidget(buildSubject(provider, auth));
      await tester.pumpAndSettle();
      expect(find.text('old@example.com'), findsOneWidget);
      expect(
        tester.widget<Switch>(find.byKey(const Key('reminder-switch'))).value,
        isTrue,
      );

      auth.switchUser('user-2', email: 'new@example.com');
      await provider.syncUid('user-2');
      await tester.pumpAndSettle();

      expect(find.text('old@example.com'), findsNothing);
      expect(find.text('new@example.com'), findsOneWidget);
      expect(
        tester.widget<Switch>(find.byKey(const Key('reminder-switch'))).value,
        isFalse,
      );
    });

    testWidgets('đăng xuất dùng AuthProvider.signOut', (tester) async {
      final auth = _FakeAuthProvider();
      final provider = await signedInProvider(_FakeProfileTable(row: _profileRow()));

      await tester.pumpWidget(buildSubject(provider, auth));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('settings-sign-out')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-sign-out')));
      await tester.pump();

      expect(auth.signOutCalled, isTrue);
    });
  });
}

Map<String, dynamic> _profileRow({int dailyGoalMinutes = 30}) {
  return {
    'id': 'user-1',
    'full_name': 'Nguyễn Ngọc Thành An',
    'student_class': '65KTPM01',
    'exam_date': '2026-12-20',
    'current_level': 'A2',
    'daily_goal_minutes': dailyGoalMinutes,
    'created_at': '2026-11-29T00:00:00Z',
    'updated_at': '2026-11-29T00:00:00Z',
  };
}

class _FakeProfileTable implements ProfileTable {
  _FakeProfileTable({Map<String, dynamic>? row}) {
    if (row != null) _row = Map<String, dynamic>.from(row);
  }

  Map<String, dynamic>? _row;
  final List<Map<String, dynamic>> updateCalls = [];

  @override
  Future<Map<String, dynamic>?> select(String id) async =>
      _row == null ? null : Map<String, dynamic>.from(_row!);

  @override
  Future<void> insert(String id) async {
    _row = {'id': id};
  }

  @override
  Future<void> update(String id, Map<String, dynamic> values) async {
    updateCalls.add(Map<String, dynamic>.from(values));
    _row = <String, dynamic>{...?_row, ...values};
  }
}

class _FakeAuthProvider extends AuthProvider {
  _FakeAuthProvider({String uid = 'user-1', String email = 'an@example.com'})
    : super(supabaseReady: false) {
    _uid = uid;
    _email = email;
  }

  String? _uid;
  String? _email;
  bool signOutCalled = false;

  @override
  String? get uid => _uid;

  @override
  User? get user {
    final uid = _uid;
    if (uid == null) return null;
    return User(
      id: uid,
      email: _email,
      appMetadata: const <String, dynamic>{},
      userMetadata: const <String, dynamic>{},
      aud: 'authenticated',
      createdAt: '2026-01-01T00:00:00Z',
    );
  }

  void switchUser(String? uid, {String? email}) {
    _uid = uid;
    _email = email;
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
  }
}

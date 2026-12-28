import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tlu_b1_daily/app.dart';
import 'package:tlu_b1_daily/features/assessment/presentation/providers/attempt_history_provider.dart';
import 'package:tlu_b1_daily/features/auth/presentation/providers/auth_provider.dart';
import 'package:tlu_b1_daily/features/auth/presentation/screens/login_screen.dart';
import 'package:tlu_b1_daily/features/b1_materials/presentation/providers/materials_provider.dart';
import 'package:tlu_b1_daily/features/exercises/presentation/providers/exercises_provider.dart';
import 'package:tlu_b1_daily/features/habit_stats/data/repositories/habit_repository.dart';
import 'package:tlu_b1_daily/features/habit_stats/presentation/providers/habit_provider.dart';
import 'package:tlu_b1_daily/features/learning_path/data/repositories/learning_path_repository.dart';
import 'package:tlu_b1_daily/features/learning_path/presentation/providers/learning_path_provider.dart';
import 'package:tlu_b1_daily/features/profile/data/repositories/profile_repository.dart';
import 'package:tlu_b1_daily/features/profile/presentation/providers/profile_provider.dart';
import 'package:tlu_b1_daily/features/profile/presentation/screens/profile_screen.dart';
import 'package:tlu_b1_daily/features/profile/presentation/screens/settings_screen.dart';

Session _session(String uid, {String? email}) {
  final user = User(
    id: uid,
    email: email ?? '$uid@example.com',
    appMetadata: const <String, dynamic>{},
    userMetadata: const <String, dynamic>{},
    aud: 'authenticated',
    createdAt: '2026-01-01T00:00:00Z',
  );
  return Session(
    accessToken: 'test-access-token',
    refreshToken: 'test-refresh-token',
    tokenType: 'bearer',
    expiresIn: 3600,
    user: user,
  );
}

Widget buildIntegrationApp(AuthProvider auth, ProfileTable table) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider(create: (_) => HabitProvider(HabitRepository())),
      ChangeNotifierProvider(create: (_) => MaterialsProvider()),
      ChangeNotifierProvider(create: (_) => ExercisesProvider()),
      ChangeNotifierProxyProvider<AuthProvider, AttemptHistoryProvider>(
        create: (_) => AttemptHistoryProvider(),
        update: (_, auth, history) => history!..loadFor(auth.uid),
      ),
      ChangeNotifierProxyProvider<AuthProvider, LearningPathProvider>(
        create:
            (_) => LearningPathProvider(
              repository: LearningPathRepository(supabaseReady: false),
            ),
        update: (_, auth, previous) {
          final provider =
              previous ??
              LearningPathProvider(
                repository: LearningPathRepository(supabaseReady: false),
              );
          Future.microtask(() => provider.syncUid(auth.uid));
          return provider;
        },
      ),
      ChangeNotifierProxyProvider<AuthProvider, ProfileProvider>(
        create:
            (_) => ProfileProvider(
              profileRepository: ProfileRepository(
                profileTable: table,
                currentUserId: () => auth.uid,
              ),
            ),
        update: (_, auth, previous) {
          final provider =
              previous ??
              ProfileProvider(
                profileRepository: ProfileRepository(
                  profileTable: table,
                  currentUserId: () => auth.uid,
                ),
              );
          Future.microtask(() => provider.syncUid(auth.uid));
          return provider;
        },
      ),
    ],
    child: const TluB1DailyApp(),
  );
}

ProfileProvider readProfile(WidgetTester tester) {
  return Provider.of<ProfileProvider>(
    tester.element(find.byType(TluB1DailyApp)),
    listen: false,
  );
}

Future<void> signIn(
  WidgetTester tester,
  StreamController<AuthState> controller,
  String uid, {
  String? email,
}) async {
  controller.add(
    AuthState(AuthChangeEvent.signedIn, _session(uid, email: email)),
  );
  await tester.pump();
  await tester.pumpAndSettle();
}

Future<void> signOut(
  WidgetTester tester,
  StreamController<AuthState> controller,
) async {
  controller.add(const AuthState(AuthChangeEvent.signedOut, null));
  await tester.pump();
  await tester.pumpAndSettle();
}

Future<void> ensureSettingsTab(WidgetTester tester) async {
  if (find.byType(SettingsScreen).evaluate().isNotEmpty) return;
  await tester.tap(find.text('Cá nhân'));
  await tester.pumpAndSettle();
}

Map<String, dynamic> profileRow(
  String uid, {
  String? fullName,
  int dailyGoalMinutes = 30,
}) {
  return <String, dynamic>{
    'id': uid,
    'full_name': fullName,
    'student_class': '65KTPM01',
    'exam_date': '2026-12-20',
    'current_level': 'A2',
    'daily_goal_minutes': dailyGoalMinutes,
    'created_at': '2026-11-29T00:00:00Z',
    'updated_at': '2026-11-29T00:00:00Z',
  };
}

class _UpdateCall {
  const _UpdateCall(this.uid, this.values);

  final String uid;
  final Map<String, dynamic> values;
}

class _IntegrationProfileTable implements ProfileTable {
  final Map<String, Map<String, dynamic>> _rows =
      <String, Map<String, dynamic>>{};
  final List<String> selectCalls = <String>[];
  final List<String> insertCalls = <String>[];
  final List<_UpdateCall> updateCalls = <_UpdateCall>[];
  final Map<String, Completer<Map<String, dynamic>?>> _deferredSelects =
      <String, Completer<Map<String, dynamic>?>>{};
  final List<Completer<void>> _deferredUpdates = <Completer<void>>[];

  Object? updateError;

  void seed(
    String uid, {
    String? fullName,
    int dailyGoalMinutes = 30,
  }) {
    _rows[uid] = profileRow(
      uid,
      fullName: fullName,
      dailyGoalMinutes: dailyGoalMinutes,
    );
  }

  Completer<Map<String, dynamic>?> deferSelect(String uid) {
    final completer = Completer<Map<String, dynamic>?>();
    _deferredSelects[uid] = completer;
    return completer;
  }

  Completer<void> deferNextUpdate() {
    final completer = Completer<void>();
    _deferredUpdates.add(completer);
    return completer;
  }

  @override
  Future<Map<String, dynamic>?> select(String id) async {
    selectCalls.add(id);
    final deferred = _deferredSelects.remove(id);
    if (deferred != null) return deferred.future;
    final row = _rows[id];
    return row == null ? null : Map<String, dynamic>.from(row);
  }

  @override
  Future<void> insert(String id) async {
    insertCalls.add(id);
    _rows.putIfAbsent(id, () => profileRow(id));
  }

  @override
  Future<void> update(String id, Map<String, dynamic> values) async {
    updateCalls.add(_UpdateCall(id, Map<String, dynamic>.from(values)));
    final deferred = _deferredUpdates.isEmpty ? null : _deferredUpdates.removeAt(0);
    if (deferred != null) await deferred.future;
    if (updateError != null) throw updateError!;
    _rows[id] = <String, dynamic>{
      ...?_rows[id],
      ...values,
      'id': id,
    };
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('A - Auth đăng nhập khởi tạo Profile lazy-create và hiển thị Settings', (
    tester,
  ) async {
    final controller = StreamController<AuthState>();
    final auth = AuthProvider(
      supabaseReady: false,
      authStateStream: controller.stream,
    );
    await auth.initialize();
    final table = _IntegrationProfileTable();

    await tester.pumpWidget(buildIntegrationApp(auth, table));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    await signIn(tester, controller, 'user-a', email: 'a@example.com');
    await ensureSettingsTab(tester);

    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('a@example.com'), findsOneWidget);
    expect(find.text('Mục tiêu hiện tại: 30 phút'), findsOneWidget);
    expect(table.insertCalls, <String>['user-a']);
    expect(readProfile(tester).uid, 'user-a');
    await controller.close();
  });

  testWidgets('B - Profile update đi qua Provider/Repository và giữ data khi lỗi', (
    tester,
  ) async {
    final controller = StreamController<AuthState>();
    final auth = AuthProvider(
      supabaseReady: false,
      authStateStream: controller.stream,
    );
    await auth.initialize();
    final table = _IntegrationProfileTable()
      ..seed('user-a', fullName: 'Tên cũ');

    await tester.pumpWidget(buildIntegrationApp(auth, table));
    await tester.pumpAndSettle();
    await signIn(tester, controller, 'user-a');
    await ensureSettingsTab(tester);
    await tester.tap(find.byKey(const Key('open-profile')));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile-edit-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('profile-full-name-field')),
      'Tên mới',
    );
    await tester.tap(find.byKey(const Key('profile-save-button')));
    await tester.pumpAndSettle();

    expect(table.updateCalls.single.uid, 'user-a');
    expect(table.updateCalls.single.values, <String, dynamic>{
      'full_name': 'Tên mới',
    });
    expect(readProfile(tester).profile!.fullName, 'Tên mới');
    expect(find.text('Tên mới'), findsOneWidget);

    table.updateError = StateError('Lưu thất bại giả lập');
    await tester.tap(find.byKey(const Key('profile-edit-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('profile-full-name-field')),
      'Tên lỗi',
    );
    await tester.tap(find.byKey(const Key('profile-save-button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Không thể cập nhật hồ sơ: Lưu thất bại giả lập'),
      findsOneWidget,
    );
    expect(readProfile(tester).profile!.fullName, 'Tên mới');
    await controller.close();
  });

  testWidgets('C - Daily Goal đi qua ProfileProvider và báo lỗi mà không đổi state', (
    tester,
  ) async {
    final controller = StreamController<AuthState>();
    final auth = AuthProvider(
      supabaseReady: false,
      authStateStream: controller.stream,
    );
    await auth.initialize();
    final table = _IntegrationProfileTable()..seed('user-a');

    await tester.pumpWidget(buildIntegrationApp(auth, table));
    await tester.pumpAndSettle();
    await signIn(tester, controller, 'user-a');
    await ensureSettingsTab(tester);

    await tester.tap(find.byKey(const Key('daily-goal-60')));
    await tester.pumpAndSettle();

    expect(table.updateCalls.single.values, <String, dynamic>{
      'daily_goal_minutes': 60,
    });
    expect(readProfile(tester).profile!.dailyGoalMinutes, 60);
    expect(find.text('Mục tiêu hiện tại: 60 phút'), findsOneWidget);

    table.updateError = StateError('Lưu mục tiêu thất bại');
    await tester.tap(find.byKey(const Key('daily-goal-30')));
    await tester.pumpAndSettle();

    expect(table.updateCalls, hasLength(2));
    expect(readProfile(tester).profile!.dailyGoalMinutes, 60);
    expect(find.text('Mục tiêu hiện tại: 60 phút'), findsOneWidget);
    expect(find.text('Không thể cập nhật hồ sơ: Lưu mục tiêu thất bại'), findsOneWidget);
    await controller.close();
  });

  testWidgets('D - Reminder persistence theo UID và reload cùng UID', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'm1_reminder_enabled_user-a': true,
      'm1_reminder_time_user-a': '06:30',
    });
    final controller = StreamController<AuthState>();
    final auth = AuthProvider(
      supabaseReady: false,
      authStateStream: controller.stream,
    );
    await auth.initialize();
    final table = _IntegrationProfileTable()
      ..seed('user-a', fullName: 'User A')
      ..seed('user-b', fullName: 'User B');
    final app = buildIntegrationApp(auth, table);

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await signIn(tester, controller, 'user-a', email: 'a@example.com');
    await ensureSettingsTab(tester);

    expect(
      tester.widget<Switch>(find.byKey(const Key('reminder-switch'))).value,
      isTrue,
    );
    expect(find.text('06:30'), findsOneWidget);

    await signIn(tester, controller, 'user-b', email: 'b@example.com');
    await ensureSettingsTab(tester);

    expect(readProfile(tester).uid, 'user-b');
    expect(find.text('User B'), findsOneWidget);
    expect(
      tester.widget<Switch>(find.byKey(const Key('reminder-switch'))).value,
      isFalse,
    );
    expect(find.text('06:30'), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('reminder-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reminder-switch')));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('m1_reminder_enabled_user-a'), isTrue);
    expect(prefs.getString('m1_reminder_time_user-a'), '06:30');
    expect(prefs.getBool('m1_reminder_enabled_user-b'), isTrue);
    expect(prefs.getString('m1_reminder_time_user-b'), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await ensureSettingsTab(tester);

    expect(
      tester.widget<Switch>(find.byKey(const Key('reminder-switch'))).value,
      isTrue,
    );
    expect(find.text('07:00'), findsOneWidget);
    await controller.close();
  });

  testWidgets('E - request User A hoàn thành muộn không ghi đè state User B', (
    tester,
  ) async {
    final controller = StreamController<AuthState>();
    final auth = AuthProvider(
      supabaseReady: false,
      authStateStream: controller.stream,
    );
    await auth.initialize();
    final table = _IntegrationProfileTable()
      ..seed('user-b', fullName: 'User B');
    final lateUserA = table.deferSelect('user-a');

    await tester.pumpWidget(buildIntegrationApp(auth, table));
    await tester.pumpAndSettle();

    final provider = readProfile(tester);
    unawaited(provider.syncUid('user-a'));
    await tester.pump();

    expect(table.selectCalls, contains('user-a'));
    expect(lateUserA.isCompleted, isFalse);

    await provider.syncUid('user-b');
    expect(provider.uid, 'user-b');
    expect(provider.profile!.fullName, 'User B');

    lateUserA.complete(profileRow('user-a', fullName: 'User A'));
    await tester.pumpAndSettle();

    expect(provider.uid, 'user-b');
    expect(provider.profile!.fullName, 'User B');
    expect(table.selectCalls, <String>['user-a', 'user-b']);
    await controller.close();
  });

  testWidgets('E - logout trong lúc update không khôi phục profile cũ', (
    tester,
  ) async {
    final controller = StreamController<AuthState>();
    final auth = AuthProvider(
      supabaseReady: false,
      authStateStream: controller.stream,
    );
    await auth.initialize();
    final table = _IntegrationProfileTable()
      ..seed('user-a', fullName: 'Tên cũ');
    final pendingUpdate = table.deferNextUpdate();

    await tester.pumpWidget(buildIntegrationApp(auth, table));
    await tester.pumpAndSettle();
    await signIn(tester, controller, 'user-a');
    await ensureSettingsTab(tester);
    await tester.tap(find.byKey(const Key('open-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-edit-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('profile-full-name-field')),
      'Tên mới',
    );
    await tester.tap(find.byKey(const Key('profile-save-button')));
    await tester.pump();

    expect(table.updateCalls, hasLength(1));
    expect(pendingUpdate.isCompleted, isFalse);

    final provider = readProfile(tester);
    await provider.syncUid(null);
    await tester.pumpAndSettle();

    expect(provider.uid, isNull);
    expect(provider.profile, isNull);

    pendingUpdate.complete();
    await tester.pumpAndSettle();

    expect(provider.uid, isNull);
    expect(provider.profile, isNull);
    expect(find.text('Không có phiên đăng nhập.'), findsOneWidget);
    expect(find.text('Tên cũ'), findsNothing);
    expect(find.text('Tên mới'), findsNothing);
    await controller.close();
  });

  testWidgets('F - Settings -> Profile details -> back và logout redirect', (
    tester,
  ) async {
    final controller = StreamController<AuthState>();
    final auth = AuthProvider(
      supabaseReady: false,
      authStateStream: controller.stream,
    );
    await auth.initialize();
    final table = _IntegrationProfileTable()
      ..seed('user-a', fullName: 'User A');

    await tester.pumpWidget(buildIntegrationApp(auth, table));
    await tester.pumpAndSettle();
    await signIn(tester, controller, 'user-a');
    await ensureSettingsTab(tester);

    await tester.tap(find.byKey(const Key('open-profile')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('User A'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(ProfileScreen), findsNothing);

    await tester.tap(find.byKey(const Key('open-profile')));
    await tester.pumpAndSettle();
    await signOut(tester, controller);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(ProfileScreen), findsNothing);
    expect(find.text('User A'), findsNothing);
    await controller.close();
  });
}

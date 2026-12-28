import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/services/supabase_bootstrap.dart';
import 'features/assessment/presentation/providers/attempt_history_provider.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/b1_materials/presentation/providers/materials_provider.dart';
import 'features/exercises/presentation/providers/exercises_provider.dart';
import 'features/learning_path/data/repositories/learning_path_repository.dart';
import 'features/learning_path/presentation/providers/learning_path_provider.dart';
import 'features/habit_stats/data/repositories/habit_repository.dart';
import 'features/habit_stats/presentation/providers/habit_provider.dart';
import 'features/profile/data/repositories/profile_repository.dart';
import 'features/profile/presentation/providers/profile_provider.dart';
import 'features/assessment/data/repositories/attempt_repository.dart';

import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('vi');
  final supabaseReady = await SupabaseBootstrap.init();
  final auth = AuthProvider(supabaseReady: supabaseReady);
  await auth.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => auth),
        ChangeNotifierProxyProvider<AuthProvider, LearningPathProvider>(
          create: (_) => LearningPathProvider(
            repository: LearningPathRepository(supabaseReady: supabaseReady),
          ),
          update: (_, auth, pathProvider) {
            final provider =
                pathProvider ??
                LearningPathProvider(
                  repository: LearningPathRepository(
                    supabaseReady: supabaseReady,
                  ),
                );
            Future.microtask(() => provider.syncUid(auth.uid));
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, ProfileProvider>(
          create: (_) => ProfileProvider(
            profileRepository: ProfileRepository(supabaseReady: supabaseReady),
          ),
          update: (_, auth, profileProvider) {
            final provider =
                profileProvider ??
                ProfileProvider(
                  profileRepository: ProfileRepository(
                    supabaseReady: supabaseReady,
                  ),
                );
            Future.microtask(() => provider.syncUid(auth.uid));
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, AttemptHistoryProvider>(
          create: (_) => AttemptHistoryProvider(
            repository: AttemptRepository(supabaseReady: supabaseReady),
          ),
          update: (_, auth, history) {
            final provider =
                history ??
                AttemptHistoryProvider(
                  repository: AttemptRepository(supabaseReady: supabaseReady),
                );
            Future.microtask(() => provider.loadFor(auth.uid));
            return provider;
          },
        ),
        ChangeNotifierProxyProvider3<
          AuthProvider,
          ProfileProvider,
          AttemptHistoryProvider,
          HabitProvider
        >(
          create: (_) =>
              HabitProvider(HabitRepository(supabaseReady: supabaseReady))
                ..restoreTimerState()
                ..loadStatistics(),
          update: (_, auth, profile, history, habitProvider) {
            final provider =
                habitProvider ??
                HabitProvider(HabitRepository(supabaseReady: supabaseReady));
            final goalMinutes = profile.profile?.dailyGoalMinutes;
            final attempts = history.attempts;
            final uid = auth.uid;
            Future.microtask(() async {
              provider.syncDailyGoalFromProfile(
                goalMinutes,
                onSaveToProfile: (minutes) async {
                  await profile.updateProfile({'daily_goal_minutes': minutes});
                },
              );
              provider.updateExternalAttempts(attempts);
              await provider.syncUid(uid);
            });
            return provider;
          },
        ),
        ChangeNotifierProvider(create: (_) => MaterialsProvider()),
        ChangeNotifierProvider(create: (_) => ExercisesProvider()),
      ],
      child: const TluB1DailyApp(),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/services/supabase_bootstrap.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/learning_path/data/repositories/learning_path_repository.dart';
import 'features/learning_path/presentation/providers/learning_path_provider.dart';
import 'features/profile/data/repositories/profile_repository.dart';
import 'features/profile/presentation/providers/profile_provider.dart';
import 'features/habit_stats/data/repositories/habit_repository.dart';
import 'features/habit_stats/presentation/providers/habit_provider.dart';

// Import Module M2
import 'features/m2_study/data/repositories/study_repository_impl.dart';
import 'features/m2_study/domain/usecases/get_daily_progress.dart';
import 'features/m2_study/domain/usecases/get_streak.dart';
import 'features/m2_study/domain/usecases/get_weekly_stats.dart';
import 'features/m2_study/domain/usecases/get_recommended_lessons.dart';
import 'features/m2_study/presentation/viewmodels/study_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final prefs = await SharedPreferences.getInstance();
  final supabaseReady = await SupabaseBootstrap.init();
  
  final auth = AuthProvider(supabaseReady: supabaseReady);
  await auth.initialize();

  // Khởi tạo Repositories cho M2 và Habit
  final studyRepository = StudyRepositoryImpl(prefs);
  final habitRepository = HabitRepository(); 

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
        ChangeNotifierProvider(
          create: (_) => HabitProvider(habitRepository)
            ..restoreTimerState()
            ..loadStatistics(),
        ),
        // Cấu hình StudyViewModel cho M2
        ChangeNotifierProvider(
          create: (_) => StudyViewModel(
            repository: studyRepository,
            getDailyProgressUseCase: GetDailyProgressUseCase(studyRepository),
            getStreakUseCase: GetStreakUseCase(studyRepository),
            getWeeklyStatsUseCase: GetWeeklyStatsUseCase(studyRepository),
            getRecommendedLessonsUseCase: GetRecommendedLessonsUseCase(studyRepository),
          ),
        ),
      ],
      child: const TluB1DailyApp(),
    ),
  );
}

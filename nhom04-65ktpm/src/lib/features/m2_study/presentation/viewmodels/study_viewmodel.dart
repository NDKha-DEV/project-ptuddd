import 'package:flutter/material.dart';
import '../../domain/models/study_session.dart';
import '../../domain/models/daily_goal.dart';
import '../../domain/models/streak_info.dart';
import '../../domain/models/recommended_lesson.dart';
import '../../domain/models/weekly_stat.dart';
import '../../domain/usecases/get_daily_progress.dart';
import '../../domain/usecases/get_streak.dart';
import '../../domain/usecases/get_weekly_stats.dart';
import '../../domain/usecases/get_recommended_lessons.dart';
import '../../domain/repositories/study_repository.dart';

class StudyViewModel extends ChangeNotifier {
  final StudyRepository repository;
  final GetDailyProgressUseCase getDailyProgressUseCase;
  final GetStreakUseCase getStreakUseCase;
  final GetWeeklyStatsUseCase getWeeklyStatsUseCase;
  final GetRecommendedLessonsUseCase getRecommendedLessonsUseCase;

  StudyViewModel({
    required this.repository,
    required this.getDailyProgressUseCase,
    required this.getStreakUseCase,
    required this.getWeeklyStatsUseCase,
    required this.getRecommendedLessonsUseCase,
  });

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  DailyProgress? _dailyProgress;
  DailyProgress? get dailyProgress => _dailyProgress;

  StreakInfo? _streakInfo;
  StreakInfo? get streakInfo => _streakInfo;

  List<StudySession> _sessions = [];
  List<StudySession> get sessions => _sessions;

  List<RecommendedLesson> _recommendedLessons = [];
  List<RecommendedLesson> get recommendedLessons => _recommendedLessons;

  List<WeeklyStat> _weeklyStats = [];
  List<WeeklyStat> get weeklyStats => _weeklyStats;

  Future<void> loadDashboardData() async {
    _isLoading = true;
    notifyListeners();

    try {
      _dailyProgress = await getDailyProgressUseCase();
      _streakInfo = await getStreakUseCase();
      _recommendedLessons = await getRecommendedLessonsUseCase();
      _sessions = await repository.getStudySessions();
      _weeklyStats = await getWeeklyStatsUseCase();
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateGoal(GoalType type, int value) async {
    await repository.updateDailyGoal(DailyGoal(type: type, value: value));
    await loadDashboardData();
  }

  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Chào buổi sáng';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }
}

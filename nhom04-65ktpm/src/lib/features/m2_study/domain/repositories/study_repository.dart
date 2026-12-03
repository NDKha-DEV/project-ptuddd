import '../models/study_session.dart';
import '../models/daily_goal.dart';
import '../models/streak_info.dart';
import '../models/weekly_stat.dart';
import '../models/recommended_lesson.dart';

abstract class StudyRepository {
  Future<List<StudySession>> getStudySessions();
  Future<void> addStudySession(StudySession session);
  
  Future<DailyGoal> getDailyGoal();
  Future<void> updateDailyGoal(DailyGoal goal);
  
  Future<StreakInfo> getStreakInfo();
  Future<List<WeeklyStat>> getWeeklyStats();
  Future<List<RecommendedLesson>> getRecommendedLessons();
}

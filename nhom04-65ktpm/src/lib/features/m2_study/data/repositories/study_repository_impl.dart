import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/study_session.dart';
import '../../domain/models/daily_goal.dart';
import '../../domain/models/streak_info.dart';
import '../../domain/models/weekly_stat.dart';
import '../../domain/models/recommended_lesson.dart';
import '../../domain/repositories/study_repository.dart';
import '../models/study_session_model.dart';

class StudyRepositoryImpl implements StudyRepository {
  final SharedPreferences _prefs;
  static const String _sessionsKey = 'study_sessions';
  static const String _goalTypeKey = 'daily_goal_type';
  static const String _goalValueKey = 'daily_goal_value';

  StudyRepositoryImpl(this._prefs);

  @override
  Future<List<StudySession>> getStudySessions() async {
    final String? sessionsJson = _prefs.getString(_sessionsKey);
    if (sessionsJson == null) {
      // Return mock data if empty
      return _getMockSessions();
    }
    final List<dynamic> decoded = jsonDecode(sessionsJson);
    return decoded.map((item) => StudySessionModel.fromJson(item)).toList();
  }

  @override
  Future<void> addStudySession(StudySession session) async {
    final sessions = await getStudySessions();
    final updatedSessions = List<StudySession>.from(sessions)..add(session);
    final encoded = jsonEncode(
      updatedSessions.map((s) => StudySessionModel.fromEntity(s).toJson()).toList(),
    );
    await _prefs.setString(_sessionsKey, encoded);
  }

  @override
  Future<DailyGoal> getDailyGoal() async {
    final typeIndex = _prefs.getInt(_goalTypeKey) ?? 0;
    final value = _prefs.getInt(_goalValueKey) ?? 5; // Default 5 sessions
    return DailyGoal(
      type: GoalType.values[typeIndex],
      value: value,
    );
  }

  @override
  Future<void> updateDailyGoal(DailyGoal goal) async {
    await _prefs.setInt(_goalTypeKey, goal.type.index);
    await _prefs.setInt(_goalValueKey, goal.value);
  }

  @override
  Future<StreakInfo> getStreakInfo() async {
    final sessions = await getStudySessions();
    if (sessions.isEmpty) {
      return const StreakInfo(currentStreak: 0, longestStreak: 0, studyDates: []);
    }

    final studyDates = sessions
        .map((s) => DateTime(s.completedAt.year, s.completedAt.month, s.completedAt.day))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    int currentStreak = 0;
    int longestStreak = 0;
    int tempStreak = 0;

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    
    // Check current streak
    DateTime checkDate = todayDate;
    if (!studyDates.contains(todayDate)) {
      checkDate = todayDate.subtract(const Duration(days: 1));
    }

    for (int i = 0; i < studyDates.length; i++) {
      if (studyDates.contains(checkDate)) {
        currentStreak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    // Longest streak calculation
    if (studyDates.isNotEmpty) {
      tempStreak = 1;
      longestStreak = 1;
      for (int i = 0; i < studyDates.length - 1; i++) {
        if (studyDates[i].difference(studyDates[i + 1]).inDays == 1) {
          tempStreak++;
        } else {
          tempStreak = 1;
        }
        if (tempStreak > longestStreak) longestStreak = tempStreak;
      }
    }

    return StreakInfo(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      studyDates: studyDates,
    );
  }

  @override
  Future<List<WeeklyStat>> getWeeklyStats() async {
    final sessions = await getStudySessions();
    if (sessions.isEmpty) return [];

    // Group sessions by week (starting Monday)
    final Map<DateTime, List<StudySession>> grouped = {};

    for (var session in sessions) {
      final date = session.completedAt;
      final startOfWeek = DateTime(date.year, date.month, date.day).subtract(Duration(days: date.weekday - 1));
      grouped.putIfAbsent(startOfWeek, () => []).add(session);
    }

    return grouped.entries.map((entry) {
      final weekSessions = entry.value;
      final totalDuration = weekSessions.fold(0, (sum, s) => sum + s.durationMinutes);
      final avgScore = weekSessions.fold(0.0, (sum, s) => sum + s.score) / weekSessions.length;
      return WeeklyStat(
        startOfWeek: entry.key,
        averageScore: avgScore,
        totalDurationMinutes: totalDuration,
      );
    }).toList()..sort((a, b) => b.startOfWeek.compareTo(a.startOfWeek));
  }

  @override
  Future<List<RecommendedLesson>> getRecommendedLessons() async {
    return [
      const RecommendedLesson(id: '1', title: 'Bài 1: Làm quen Flutter', description: 'Tiếp tục học phần UI cơ bản', isInProgress: true),
      const RecommendedLesson(id: '2', title: 'Bài 2: State Management', description: 'Học về Provider và Bloc'),
    ];
  }

  List<StudySession> _getMockSessions() {
    final now = DateTime.now();
    List<StudySession> mocks = [];
    final randomTimes = [
      (h: 8, m: 15), (h: 10, m: 30), (h: 14, m: 45), (h: 19, m: 20), (h: 21, m: 05)
    ];
    
    // Tạo dữ liệu cho 28 ngày (4 tuần)
    for (int i = 0; i < 28; i++) {
      // Bỏ qua một số ngày để tạo khoảng trống (gap) trong streak
      if (i == 4 || i == 12 || i == 20) continue;
      
      final date = now.subtract(Duration(days: i));
      final time = randomTimes[i % randomTimes.length];
      final sessionDate = DateTime(date.year, date.month, date.day, time.h, time.m);

      mocks.add(StudySession(
        id: 'mock_$i',
        lessonName: 'Bài học ${28 - i}',
        durationMinutes: 20 + (i % 5) * 10, // 20-60 phút
        score: double.parse((7.0 + (i % 4) * 0.8).toStringAsFixed(1)), // Thang điểm 10: 7.0 - 9.4
        completedAt: sessionDate,
      ));
    }
    return mocks;
  }
}

import '../models/streak_info.dart';
import '../repositories/study_repository.dart';

class GetStreakUseCase {
  final StudyRepository repository;

  GetStreakUseCase(this.repository);

  Future<StreakInfo> call() async {
    final sessions = await repository.getStudySessions();
    if (sessions.isEmpty) {
      return const StreakInfo(currentStreak: 0, longestStreak: 0, studyDates: []);
    }

    // Normalize dates to midnight for comparison, remove duplicates (multiple sessions per day)
    final studyDates = sessions
        .map((s) => DateTime(s.completedAt.year, s.completedAt.month, s.completedAt.day))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a)); // Descending: Today, Yesterday, ...

    int currentStreak = 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    // Calculate current streak
    if (studyDates.contains(today)) {
      currentStreak = 1;
      DateTime checkDate = yesterday;
      while (studyDates.contains(checkDate)) {
        currentStreak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      }
    } else if (studyDates.contains(yesterday)) {
      // Streak still alive if they studied yesterday but haven't today yet
      currentStreak = 1;
      DateTime checkDate = yesterday.subtract(const Duration(days: 1));
      while (studyDates.contains(checkDate)) {
        currentStreak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      }
    }

    // Calculate longest streak
    int longestStreak = 0;
    if (studyDates.isNotEmpty) {
      int tempStreak = 1;
      longestStreak = 1;
      // studyDates is sorted descending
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
}

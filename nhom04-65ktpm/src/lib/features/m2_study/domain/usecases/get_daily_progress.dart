import '../models/daily_goal.dart';
import '../repositories/study_repository.dart';

class DailyProgress {
  final int current;
  final int target;
  final double percentage;
  final GoalType type;

  DailyProgress({
    required this.current,
    required this.target,
    required this.percentage,
    required this.type,
  });
}

class GetDailyProgressUseCase {
  final StudyRepository repository;

  GetDailyProgressUseCase(this.repository);

  Future<DailyProgress> call() async {
    final goal = await repository.getDailyGoal();
    final sessions = await repository.getStudySessions();
    
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    final todaySessions = sessions.where((s) {
      final sessionDate = DateTime(s.completedAt.year, s.completedAt.month, s.completedAt.day);
      return sessionDate.isAtSameMomentAs(today);
    }).toList();

    int currentValue = 0;
    if (goal.type == GoalType.sessions) {
      currentValue = todaySessions.length;
    } else {
      currentValue = todaySessions.fold(0, (sum, s) => sum + s.durationMinutes);
    }

    return DailyProgress(
      current: currentValue,
      target: goal.value,
      percentage: (currentValue / goal.value).clamp(0.0, 1.0),
      type: goal.type,
    );
  }
}

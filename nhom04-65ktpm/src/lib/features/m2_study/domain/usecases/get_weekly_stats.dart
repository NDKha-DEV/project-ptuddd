import '../models/weekly_stat.dart';
import '../repositories/study_repository.dart';

class GetWeeklyStatsUseCase {
  final StudyRepository repository;

  GetWeeklyStatsUseCase(this.repository);

  Future<List<WeeklyStat>> call() async {
    return await repository.getWeeklyStats();
  }
}

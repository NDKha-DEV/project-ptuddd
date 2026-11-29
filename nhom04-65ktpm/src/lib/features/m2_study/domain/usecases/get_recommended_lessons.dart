import '../models/recommended_lesson.dart';
import '../repositories/study_repository.dart';

class GetRecommendedLessonsUseCase {
  final StudyRepository repository;

  GetRecommendedLessonsUseCase(this.repository);

  Future<List<RecommendedLesson>> call() async {
    return await repository.getRecommendedLessons();
  }
}

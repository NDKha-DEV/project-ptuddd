import '../../domain/models/study_session.dart';

class StudySessionModel extends StudySession {
  const StudySessionModel({
    required super.id,
    required super.lessonName,
    required super.durationMinutes,
    required super.score,
    required super.completedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lessonName': lessonName,
      'durationMinutes': durationMinutes,
      'score': score,
      'completedAt': completedAt.toIso8601String(),
    };
  }

  factory StudySessionModel.fromJson(Map<String, dynamic> json) {
    return StudySessionModel(
      id: json['id'],
      lessonName: json['lessonName'],
      durationMinutes: json['durationMinutes'],
      score: (json['score'] as num).toDouble(),
      completedAt: DateTime.parse(json['completedAt']),
    );
  }

  factory StudySessionModel.fromEntity(StudySession entity) {
    return StudySessionModel(
      id: entity.id,
      lessonName: entity.lessonName,
      durationMinutes: entity.durationMinutes,
      score: entity.score,
      completedAt: entity.completedAt,
    );
  }
}

import 'package:equatable/equatable.dart';

class StudySession extends Equatable {
  final String id;
  final String lessonName;
  final int durationMinutes;
  final double score;
  final DateTime completedAt;

  const StudySession({
    required this.id,
    required this.lessonName,
    required this.durationMinutes,
    required this.score,
    required this.completedAt,
  });

  @override
  List<Object?> get props => [id, lessonName, durationMinutes, score, completedAt];
}

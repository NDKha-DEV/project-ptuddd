
class StudySessionModel {
  final String id;
  final String habitId;
  final String habitName;
  final DateTime startedAt;
  final int durationMinutes;
  final bool isCompleted;

  const StudySessionModel({
    required this.id,
    this.habitId = '',
    this.habitName = '',
    required this.startedAt,
    required this.durationMinutes,
    this.isCompleted = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'habitId': habitId,
      'habitName': habitName,
      'startedAt': startedAt.toIso8601String(),
      'durationMinutes': durationMinutes,
      'isCompleted': isCompleted,
    };
  }

  factory StudySessionModel.fromMap(Map<String, dynamic> map) {
    return StudySessionModel(
      id: map['id'] as String,
      habitId: map['habitId'] as String? ?? '',
      habitName: map['habitName'] as String? ?? '',
      startedAt: DateTime.parse(map['startedAt'] as String),
      durationMinutes: map['durationMinutes'] as int? ?? 0,
      isCompleted: map['isCompleted'] as bool? ?? false,
    );
  }
}

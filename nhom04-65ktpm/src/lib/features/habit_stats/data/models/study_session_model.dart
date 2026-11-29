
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
    final rawDate = map['startedAt'];
    final parsedDate = DateTime.tryParse(
      rawDate?.toString() ?? '',
    );

    final rawDuration = map['durationMinutes'];

    return StudySessionModel(
      id: map['id']?.toString() ?? '',
      habitId: map['habitId']?.toString() ?? '',
      habitName: map['habitName']?.toString() ?? '',
      startedAt: parsedDate ?? DateTime.now(),
      durationMinutes: rawDuration is num
          ? rawDuration.toInt()
          : int.tryParse(rawDuration?.toString() ?? '') ?? 0,
      isCompleted: map['isCompleted'] == true ||
          map['isCompleted'] == 1 ||
          map['isCompleted'] == 'true',
    );
  }

  StudySessionModel copyWith({
    String? id,
    String? habitId,
    String? habitName,
    DateTime? startedAt,
    int? durationMinutes,
    bool? isCompleted,
  }) {
    return StudySessionModel(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      habitName: habitName ?? this.habitName,
      startedAt: startedAt ?? this.startedAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

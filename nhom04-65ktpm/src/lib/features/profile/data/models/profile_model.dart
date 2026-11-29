class Profile {
  const Profile({
    required this.id,
    this.fullName,
    this.studentClass,
    this.examDate,
    this.currentLevel,
    this.dailyGoalMinutes = 30,
    this.createdAt,
    this.updatedAt,
  });

  static const int defaultDailyGoalMinutes = 30;

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      fullName: json['full_name'] as String?,
      studentClass: json['student_class'] as String?,
      examDate: parsePostgresDate(json['exam_date'] as String?),
      currentLevel: json['current_level'] as String?,
      dailyGoalMinutes: (json['daily_goal_minutes'] as num?)?.round() ??
          defaultDailyGoalMinutes,
      createdAt: _parseTimestamp(json['created_at'] as String?),
      updatedAt: _parseTimestamp(json['updated_at'] as String?),
    );
  }

  final String id;
  final String? fullName;
  final String? studentClass;
  final DateTime? examDate;
  final String? currentLevel;
  final int dailyGoalMinutes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static DateTime? parsePostgresDate(Object? value) {
    if (value == null) return null;
    final parsed = value is DateTime
        ? value
        : DateTime.tryParse(value.toString().trim());
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static String formatPostgresDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static DateTime? _parseTimestamp(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'student_class': studentClass,
      'exam_date': examDate == null ? null : formatPostgresDate(examDate!),
      'current_level': currentLevel,
      'daily_goal_minutes': dailyGoalMinutes,
      'created_at': createdAt?.toUtc().toIso8601String(),
      'updated_at': updatedAt?.toUtc().toIso8601String(),
    };
  }

  Profile copyWith({
    String? id,
    String? fullName,
    String? studentClass,
    DateTime? examDate,
    String? currentLevel,
    int? dailyGoalMinutes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Profile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      studentClass: studentClass ?? this.studentClass,
      examDate: examDate ?? this.examDate,
      currentLevel: currentLevel ?? this.currentLevel,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Profile &&
        other.id == id &&
        other.fullName == fullName &&
        other.studentClass == studentClass &&
        other.examDate == examDate &&
        other.currentLevel == currentLevel &&
        other.dailyGoalMinutes == dailyGoalMinutes &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        fullName,
        studentClass,
        examDate,
        currentLevel,
        dailyGoalMinutes,
        createdAt,
        updatedAt,
      );
}

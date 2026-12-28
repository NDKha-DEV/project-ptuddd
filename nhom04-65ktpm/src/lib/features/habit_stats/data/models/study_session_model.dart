class StudySegment {
  final DateTime start;
  final DateTime end;

  const StudySegment({required this.start, required this.end});

  Map<String, dynamic> toJson() => {
    'start': start.toUtc().toIso8601String(),
    'end': end.toUtc().toIso8601String(),
  };

  factory StudySegment.fromJson(Map<String, dynamic> json) {
    final start =
        DateTime.tryParse(json['start']?.toString() ?? '') ?? DateTime.now();
    final end = DateTime.tryParse(json['end']?.toString() ?? '') ?? start;
    return StudySegment(
      start: start.toLocal(),
      end: end.isBefore(start) ? start.toLocal() : end.toLocal(),
    );
  }
}

class StudySessionModel {
  final String id;
  final String habitId;
  final String habitName;
  final DateTime startedAt;
  final DateTime completedAt;
  final int durationMinutes;
  final bool isCompleted;
  final List<StudySegment> segments;

  StudySessionModel({
    required this.id,
    this.habitId = '',
    this.habitName = '',
    required this.startedAt,
    DateTime? completedAt,
    required this.durationMinutes,
    this.isCompleted = false,
    List<StudySegment>? segments,
  }) : completedAt =
           completedAt ?? startedAt.add(Duration(minutes: durationMinutes)),
       segments =
           segments ??
           [
             StudySegment(
               start: startedAt,
               end:
                   completedAt ??
                   startedAt.add(Duration(minutes: durationMinutes)),
             ),
           ];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'habitId': habitId,
      'habitName': habitName,
      'startedAt': startedAt.toIso8601String(),
      'completedAt': completedAt.toIso8601String(),
      'durationMinutes': durationMinutes,
      'isCompleted': isCompleted,
      'segments': segments.map((s) => s.toJson()).toList(),
    };
  }

  Map<String, dynamic> toSupabaseRow(String userId) {
    final safeCompleted = completedAt.isBefore(startedAt)
        ? startedAt
        : completedAt;
    final planned = [30, 45, 60].contains(durationMinutes)
        ? durationMinutes
        : 30;
    final safeSegments = segments.isNotEmpty
        ? segments
        : [StudySegment(start: startedAt, end: safeCompleted)];

    return {
      'user_id': userId,
      'id': id,
      'started_at': startedAt.toUtc().toIso8601String(),
      'completed_at': safeCompleted.toUtc().toIso8601String(),
      'planned_minutes': planned,
      'segments': safeSegments.map((s) => s.toJson()).toList(),
    };
  }

  factory StudySessionModel.fromSupabaseRow(Map<String, dynamic> row) {
    final started =
        (DateTime.tryParse(row['started_at']?.toString() ?? '') ??
                DateTime.now())
            .toLocal();
    final completed =
        (DateTime.tryParse(row['completed_at']?.toString() ?? '') ?? started)
            .toLocal();
    final planned = (row['planned_minutes'] as num?)?.toInt() ?? 30;
    final rawSegments = row['segments'];
    final parsedSegments = rawSegments is List
        ? [
            for (final item in rawSegments)
              if (item is Map)
                StudySegment.fromJson(Map<String, dynamic>.from(item)),
          ]
        : <StudySegment>[];

    return StudySessionModel(
      id: row['id']?.toString() ?? '',
      startedAt: started,
      completedAt: completed.isBefore(started) ? started : completed,
      durationMinutes: planned,
      isCompleted: true,
      segments: parsedSegments,
    );
  }

  factory StudySessionModel.fromMap(Map<String, dynamic> map) {
    final parsedStart =
        DateTime.tryParse(map['startedAt']?.toString() ?? '') ?? DateTime.now();
    final rawDuration = map['durationMinutes'];
    final duration = rawDuration is num
        ? rawDuration.toInt()
        : int.tryParse(rawDuration?.toString() ?? '') ?? 0;
    final parsedCompleted =
        DateTime.tryParse(map['completedAt']?.toString() ?? '') ??
        parsedStart.add(Duration(minutes: duration));

    final rawSegments = map['segments'];
    final parsedSegments = rawSegments is List
        ? [
            for (final item in rawSegments)
              if (item is Map)
                StudySegment.fromJson(Map<String, dynamic>.from(item)),
          ]
        : null;

    return StudySessionModel(
      id: map['id']?.toString() ?? '',
      habitId: map['habitId']?.toString() ?? '',
      habitName: map['habitName']?.toString() ?? '',
      startedAt: parsedStart,
      completedAt: parsedCompleted,
      durationMinutes: duration,
      isCompleted:
          map['isCompleted'] == true ||
          map['isCompleted'] == 1 ||
          map['isCompleted'] == 'true',
      segments: parsedSegments,
    );
  }

  StudySessionModel copyWith({
    String? id,
    String? habitId,
    String? habitName,
    DateTime? startedAt,
    DateTime? completedAt,
    int? durationMinutes,
    bool? isCompleted,
    List<StudySegment>? segments,
  }) {
    return StudySessionModel(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      habitName: habitName ?? this.habitName,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      isCompleted: isCompleted ?? this.isCompleted,
      segments: segments ?? this.segments,
    );
  }
}

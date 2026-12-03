import 'package:equatable/equatable.dart';

class StreakInfo extends Equatable {
  final int currentStreak;
  final int longestStreak;
  final List<DateTime> studyDates;

  const StreakInfo({
    required this.currentStreak,
    required this.longestStreak,
    required this.studyDates,
  });

  @override
  List<Object?> get props => [currentStreak, longestStreak, studyDates];
}

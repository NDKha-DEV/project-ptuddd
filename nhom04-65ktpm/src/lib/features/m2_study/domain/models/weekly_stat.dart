import 'package:equatable/equatable.dart';

class WeeklyStat extends Equatable {
  final DateTime startOfWeek;
  final double averageScore;
  final int totalDurationMinutes;

  const WeeklyStat({
    required this.startOfWeek,
    required this.averageScore,
    required this.totalDurationMinutes,
  });

  @override
  List<Object?> get props => [startOfWeek, averageScore, totalDurationMinutes];
}

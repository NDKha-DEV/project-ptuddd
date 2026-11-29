import 'package:equatable/equatable.dart';

enum GoalType { sessions, minutes }

class DailyGoal extends Equatable {
  final GoalType type;
  final int value;

  const DailyGoal({
    required this.type,
    required this.value,
  });

  @override
  List<Object?> get props => [type, value];
}

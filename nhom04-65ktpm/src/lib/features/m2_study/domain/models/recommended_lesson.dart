import 'package:equatable/equatable.dart';

class RecommendedLesson extends Equatable {
  final String id;
  final String title;
  final String description;
  final bool isInProgress;

  const RecommendedLesson({
    required this.id,
    required this.title,
    required this.description,
    this.isInProgress = false,
  });

  @override
  List<Object?> get props => [id, title, description, isInProgress];
}

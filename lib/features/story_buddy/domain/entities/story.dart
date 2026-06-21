import 'quiz.dart';

/// Domain entity wrapping a story + its follow-up quiz.
class Story {
  final String title;
  final String body;
  final QuizQuestion quiz;

  const Story({
    required this.title,
    required this.body,
    required this.quiz,
  });
}

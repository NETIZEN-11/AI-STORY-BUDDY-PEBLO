/// Pure domain entity for a quiz question.
///
/// Lives in the domain layer so the renderer and entities don't depend
/// on any data-layer DTO. Mapping from `QuizDto` is done in the repository.
class QuizQuestion {
  final String question;
  final List<String> options;
  final String answer;

  const QuizQuestion({
    required this.question,
    required this.options,
    required this.answer,
  });

  Map<String, dynamic> toJson() => {
        'question': question,
        'options': options,
        'answer': answer,
      };
}

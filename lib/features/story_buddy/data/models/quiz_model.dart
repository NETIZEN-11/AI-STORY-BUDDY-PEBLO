import '../../domain/entities/quiz.dart';

/// Data Transfer Object for a single quiz question.
///
/// Validates the wire-format payload and maps to the domain [QuizQuestion].
///
/// Throws [FormatException] if the JSON is malformed or missing fields.
class QuizDto {
  final String question;
  final List<String> options;
  final String answer;

  const QuizDto({
    required this.question,
    required this.options,
    required this.answer,
  });

  /// Parse from backend-style JSON.
  ///
  /// Strict validation:
  ///   * required fields present
  ///   * ≥2 options
  ///   * every option is a String (no silent `toString()` coercion)
  ///   * the answer appears verbatim in the options list
  factory QuizDto.fromJson(Map<String, dynamic> json) {
    final question = json['question'];
    final optionsRaw = json['options'];
    final answer = json['answer'];

    if (question is! String ||
        optionsRaw is! List ||
        answer is! String) {
      throw const FormatException('Quiz JSON missing required fields.');
    }
    if (question.trim().isEmpty) {
      throw const FormatException('Quiz question is empty.');
    }
    if (optionsRaw.length < 2) {
      throw const FormatException('Quiz requires at least 2 options.');
    }

    final options = <String>[];
    for (final raw in optionsRaw) {
      if (raw is! String) {
        throw const FormatException('Quiz options must all be strings.');
      }
      if (raw.isEmpty) {
        throw const FormatException('Quiz options must not be empty strings.');
      }
      options.add(raw);
    }

    // BUG-013 fix: guard against the "answer not in options" trap state
    // that would leave the user unable to win.
    if (!options.contains(answer)) {
      throw const FormatException(
          'Quiz answer is not present in the options list.');
    }

    return QuizDto(
      question: question,
      options: List<String>.unmodifiable(options),
      answer: answer,
    );
  }

  /// Map this DTO to a pure domain entity.
  QuizQuestion toDomain() => QuizQuestion(
        question: question,
        options: options,
        answer: answer,
      );
}

/// Data Transfer Object for a list of quiz questions.
///
/// Wraps the JSON shape `{ "questions": [ {...}, {...} ] }` and maps
/// to a list of pure-domain [QuizQuestion]s.
class QuizListDto {
  final List<QuizDto> questions;

  const QuizListDto({required this.questions});

  /// Parse from a wire payload shaped like `{ "questions": [...] }`.
  ///
  /// Throws [FormatException] if `questions` is missing, not a list, or
  /// empty, or if any inner question is malformed (validation is delegated
  /// to [QuizDto.fromJson]).
  factory QuizListDto.fromJson(Map<String, dynamic> json) {
    final raw = json['questions'];
    if (raw is! List) {
      throw const FormatException('Quiz JSON missing "questions" array.');
    }
    if (raw.isEmpty) {
      throw const FormatException('Quiz JSON contains no questions.');
    }
    final parsed = <QuizDto>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Each question must be a JSON object.');
      }
      parsed.add(QuizDto.fromJson(item));
    }
    return QuizListDto(questions: List<QuizDto>.unmodifiable(parsed));
  }

  /// Map every DTO in the list to a pure-domain [QuizQuestion].
  List<QuizQuestion> toDomain() =>
      questions.map((d) => d.toDomain()).toList(growable: false);
}

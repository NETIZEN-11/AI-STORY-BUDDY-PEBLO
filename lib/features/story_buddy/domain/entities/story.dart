import 'quiz.dart';

/// Domain entity wrapping a story + its follow-up quiz questions.
///
/// Carries a list of questions so the screen can advance through them
/// one at a time and the data layer can model any length without
/// reshaping.
///
/// BUG-060 fix: the title and body are stored once (in the active
/// locale) and the screen is responsible for reading the *localized*
/// text from `AppLocalizations`. The repository's English fixture is
/// kept as a graceful fallback only when the device locale has no
/// translation registered — see [Story.resolveLocalized] for the
/// resolution rules.
class Story {
  /// Story title in the locale resolved by the repository.
  final String title;

  /// Story body in the locale resolved by the repository.
  final String body;

  /// Per-question list (validated to be non-empty by the DTO).
  final List<QuizQuestion> quizzes;

  const Story({
    required this.title,
    required this.body,
    required this.quizzes,
  });
}

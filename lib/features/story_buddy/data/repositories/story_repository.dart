import 'dart:convert';
import 'dart:ui' show Locale;

import '../../domain/entities/story.dart';
import '../models/quiz_model.dart';

/// In a real build this would hit our backend. For the challenge we
/// use a local fixture wrapped in the same async contract, so swapping
/// it for an HTTP call later requires no UI changes.
abstract class StoryRepository {
  /// Fetch the story translated into [locale].
  Future<Story> fetchCurrentStory(Locale locale);
}

/// Local fixture repository.
///
/// The story text and quiz payload are encoded as JSON so the data
/// layer exercises the same parse / validate path that an HTTP-backed
/// implementation will use.
class LocalStoryRepository implements StoryRepository {
  // Mirror of lib/l10n/app_en.arb poemBody, kept as JSON to flow through
  // the validation path on every fetch.
  static const String _poemTitleEn = 'Milo the Little Kitten';
  static const String _poemBodyEn =
      'Milo the kitten tiptoed out one day,\nTo chase the silver raindrops at play. '
      'The garden was wet, the puddles were deep,\nAnd Milo was lost, with a scared little peep.\n\n'
      'He mewed and he mewed for his warm yellow bed,\nAnd thought of the saucer of milk just ahead. '
      'Then out from the hedge came a firefly bright,\nWho hummed, "Follow me, little one — follow my light."\n\n'
      'They splashed through the rain, through the whispering trees,\n'
      'Past robins and hedgehogs and buzzing bumblebees. '
      'The firefly glowed like a tiny gold star,\nAnd Milo felt brave, no matter how far.\n\n'
      'At last through the gate, he saw home\'s golden glow,\nHe purred, "Thank you, friend," with a heart all aglow. '
      'He curled on his blanket, soft, snug, and warm,\nSafe, sleepy, and dreaming — safe from the storm.';

  static const String _quizPayload = '''
{
  "questions": [
    {
      "question": "What is the name of the little kitten in the poem?",
      "options": ["Milo", "Pip", "Luna", "Whiskers"],
      "answer": "Milo"
    },
    {
      "question": "What was Milo chasing at the start of the poem?",
      "options": ["A red ball", "Silver raindrops", "A yellow bird", "A wet leaf"],
      "answer": "Silver raindrops"
    },
    {
      "question": "Who came out of the hedge to help Milo find his way?",
      "options": ["A friendly firefly", "A buzzing bee", "A robin", "A hedgehog"],
      "answer": "A friendly firefly"
    },
    {
      "question": "Where did Milo fall asleep at the end?",
      "options": ["In a tree", "Under the hedge", "On his warm blanket at home", "By the puddles"],
      "answer": "On his warm blanket at home"
    }
  ]
}
''';

  @override
  Future<Story> fetchCurrentStory(Locale locale) async {
    // Simulated network latency to exercise the loading state.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final quizzes = QuizListDto.fromJson(
      jsonDecode(_quizPayload) as Map<String, dynamic>,
    ).toDomain();

    return Story(title: _poemTitleEn, body: _poemBodyEn, quizzes: quizzes);
  }
}

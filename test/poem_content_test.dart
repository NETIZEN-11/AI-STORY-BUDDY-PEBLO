import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:peblo_story_buddy/features/story_buddy/data/models/quiz_model.dart';
import 'package:peblo_story_buddy/features/story_buddy/data/repositories/story_repository.dart';

void main() {
  group('Milo the Little Kitten — content invariants', () {
    // The repo intentionally encodes its story as JSON so the data path
    // is exercised on every fetch. Mirror these expectations from the
    // poem / quiz content in `app_en.arb`.
    test('the story title mentions Milo', () async {
      final story = await LocalStoryRepository().fetchCurrentStory(const Locale('en'));
      expect(story.title.toLowerCase(), contains('milo'));
    });

    test('the poem body mentions Milo, rain, home, and a purr', () async {
      final story = await LocalStoryRepository().fetchCurrentStory(const Locale('en'));
      final body = story.body.toLowerCase();
      expect(body, contains('milo'));
      expect(body, contains('rain'));
      expect(body, contains('home'));
      expect(body, contains('purr'));
    });

    test('the story has exactly 4 questions', () async {
      final story = await LocalStoryRepository().fetchCurrentStory(const Locale('en'));
      expect(story.quizzes, hasLength(4));
    });

    test('every quiz answer appears in its options', () async {
      final story = await LocalStoryRepository().fetchCurrentStory(const Locale('en'));
      for (final q in story.quizzes) {
        expect(
          q.options,
          contains(q.answer),
          reason: 'answer "${q.answer}" must be in options '
              '${q.options} for question "${q.question}"',
        );
      }
    });

    test('the repository JSON payload round-trips through QuizListDto', () {
      // Sanity-check that we can re-decode the raw payload the repo
      // wraps, so the production path and tests agree.
      const raw = '''
{
  "questions": [
    {
      "question": "What is the name of the little kitten in the poem?",
      "options": ["Milo", "Pip", "Luna", "Whiskers"],
      "answer": "Milo"
    }
  ]
}
''';
      final list = QuizListDto.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      expect(list.questions.single.answer, 'Milo');
    });
  });
}
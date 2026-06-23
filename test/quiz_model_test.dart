import 'package:flutter_test/flutter_test.dart';
import 'package:peblo_story_buddy/features/story_buddy/data/models/quiz_model.dart';

void main() {
  group('QuizDto.fromJson', () {
    test('parses a valid 4-option quiz', () {
      final json = {
        'question': 'What colour was Pip the Robot\'s lost gear?',
        'options': ['Red', 'Green', 'Blue', 'Yellow'],
        'answer': 'Blue',
      };
      final q = QuizDto.fromJson(json);
      expect(q.options.length, 4);
      expect(q.answer, 'Blue');
    });

    test('parses a 3-option quiz without code changes', () {
      final json = {
        'question': 'Pick the largest planet',
        'options': ['Earth', 'Mars', 'Jupiter'],
        'answer': 'Jupiter',
      };
      final q = QuizDto.fromJson(json);
      expect(q.options.length, 3);
    });

    test('parses a 5-option quiz without code changes', () {
      final json = {
        'question': 'Pick an odd number',
        'options': ['One', 'Two', 'Three', 'Four', 'Five'],
        'answer': 'Three',
      };
      final q = QuizDto.fromJson(json);
      expect(q.options.length, 5);
    });

    test('throws on missing fields', () {
      expect(
        () => QuizDto.fromJson({'question': 'x', 'options': []}),
        throwsA(isA<FormatException>()),
      );
    });

    // BUG-013 regression: an answer that isn't in the options list would
    // trap the user — no option could ever be "correct".
    test('throws when answer is not in options (BUG-013 regression)', () {
      expect(
        () => QuizDto.fromJson({
          'question': 'Pick red',
          'options': ['Blue', 'Green', 'Yellow'],
          'answer': 'Red',
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('toDomain produces a pure-domain QuizQuestion', () {
      final q = QuizDto.fromJson({
        'question': 'q',
        'options': ['a', 'b'],
        'answer': 'a',
      }).toDomain();
      expect(q.answer, 'a');
      expect(q.options, ['a', 'b']);
    });
  });

  group('QuizListDto.fromJson', () {
    const valid = {
      'questions': [
        {
          'question': 'q1',
          'options': ['a', 'b'],
          'answer': 'a',
        },
        {
          'question': 'q2',
          'options': ['c', 'd', 'e'],
          'answer': 'd',
        },
      ],
    };

    test('parses a 2-question list', () {
      final list = QuizListDto.fromJson(valid);
      expect(list.questions.length, 2);
      expect(list.toDomain().map((q) => q.answer), ['a', 'd']);
    });

    test('parses the 4-question Milo list end-to-end', () {
      final list = QuizListDto.fromJson({
        'questions': [
          {
            'question': 'What is the name of the little kitten in the poem?',
            'options': ['Milo', 'Pip', 'Luna', 'Whiskers'],
            'answer': 'Milo',
          },
          {
            'question': 'What was Milo chasing at the start of the poem?',
            'options': ['A red ball', 'Silver raindrops', 'A yellow bird', 'A wet leaf'],
            'answer': 'Silver raindrops',
          },
          {
            'question': 'Who came out of the hedge to help Milo find his way?',
            'options': ['A friendly firefly', 'A buzzing bee', 'A robin', 'A hedgehog'],
            'answer': 'A friendly firefly',
          },
          {
            'question': 'Where did Milo fall asleep at the end?',
            'options': ['In a tree', 'Under the hedge', 'On his warm blanket at home', 'By the puddles'],
            'answer': 'On his warm blanket at home',
          },
        ],
      });
      expect(list.questions.length, 4);
      expect(list.toDomain().last.answer, 'On his warm blanket at home');
    });

    test('throws when "questions" is missing', () {
      expect(
        () => QuizListDto.fromJson({}),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws when "questions" is empty', () {
      expect(
        () => QuizListDto.fromJson({'questions': []}),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws when an inner question is malformed', () {
      expect(
        () => QuizListDto.fromJson({
          'questions': [
            {'question': 'ok', 'options': ['a', 'b'], 'answer': 'a'},
            {'question': 'bad', 'options': []},
          ],
        }),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
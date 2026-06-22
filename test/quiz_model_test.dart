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
}
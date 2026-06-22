import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:peblo_story_buddy/features/story_buddy/data/models/quiz_model.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/widgets/option_tile.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/widgets/quiz_card.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/providers/quiz_provider.dart';

void main() {
  Widget host(Widget child, {List<Override> overrides = const []}) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  // flutter_animate starts timers for its shake animation; pump past them
  // so the test doesn't trip the "pending Timer" assertion.
  Future<void> flushAnimations(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 2));
  }

  group('QuizCard data-driven rendering', () {
    testWidgets('renders the question text from JSON', (tester) async {
      final q = QuizDto.fromJson({
        'question': 'What colour was Pip the Robot\'s lost gear?',
        'options': ['Red', 'Green', 'Blue', 'Yellow'],
        'answer': 'Blue',
      }).toDomain();

      await tester.pumpWidget(host(
        QuizCard(question: q, onAnswer: (_) {}),
      ));

      expect(
        find.text('What colour was Pip the Robot\'s lost gear?'),
        findsOneWidget,
      );
      await flushAnimations(tester);
    });

    testWidgets('renders N options for a 3-option quiz', (tester) async {
      final q = QuizDto.fromJson({
        'question': 'Pick the largest planet',
        'options': ['Earth', 'Mars', 'Jupiter'],
        'answer': 'Jupiter',
      }).toDomain();

      await tester.pumpWidget(host(
        QuizCard(question: q, onAnswer: (_) {}),
      ));

      expect(find.byType(OptionTile), findsNWidgets(3));
      expect(find.text('Earth'), findsOneWidget);
      expect(find.text('Mars'), findsOneWidget);
      expect(find.text('Jupiter'), findsOneWidget);
      await flushAnimations(tester);
    });

    testWidgets('renders N options for a 5-option quiz without code changes',
        (tester) async {
      final q = QuizDto.fromJson({
        'question': 'Pick an odd number',
        'options': ['One', 'Two', 'Three', 'Four', 'Five'],
        'answer': 'Three',
      }).toDomain();

      await tester.pumpWidget(host(
        QuizCard(question: q, onAnswer: (_) {}),
      ));

      expect(find.byType(OptionTile), findsNWidgets(5));
      await flushAnimations(tester);
    });

    testWidgets('selecting the correct answer reports it via onAnswer',
        (tester) async {
      String? picked;
      final q = QuizDto.fromJson({
        'question': 'Pick blue',
        'options': ['Red', 'Green', 'Blue', 'Yellow'],
        'answer': 'Blue',
      }).toDomain();

      await tester.pumpWidget(host(
        QuizCard(
          question: q,
          onAnswer: (v) => picked = v,
        ),
      ));

      await tester.tap(find.text('Blue'));
      await flushAnimations(tester);

      expect(picked, 'Blue');
    });

    testWidgets('selecting a wrong answer moves controller to QuizWrong',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final q = QuizDto.fromJson({
        'question': 'Pick blue',
        'options': ['Red', 'Green', 'Blue', 'Yellow'],
        'answer': 'Blue',
      }).toDomain();

      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: QuizCard(
              question: q,
              onAnswer: (v) => container
                  .read(quizControllerProvider.notifier)
                  .markWrong(v),
            ),
          ),
        ),
      ));

      await tester.tap(find.text('Red'));
      // Pump for longer than the shake animation duration so any
      // animation timers from flutter_animate complete.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(seconds: 5));

      final state = container.read(quizControllerProvider);
      expect(state, isA<QuizWrong>());
      expect((state as QuizWrong).selected, 'Red');
    });
  });
}

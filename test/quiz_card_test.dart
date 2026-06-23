import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:peblo_story_buddy/features/story_buddy/data/models/quiz_model.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/widgets/option_tile.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/widgets/quiz_card.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/providers/quiz_provider.dart';
import 'package:peblo_story_buddy/l10n/app_localizations.dart';

void main() {
  Widget host(Widget child, {List<Override> overrides = const []}) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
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
        QuizCard(
          question: q,
          onAnswer: (_) {},
          currentIndex: 0,
          totalCount: 4,
        ),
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
        QuizCard(
          question: q,
          onAnswer: (_) {},
          currentIndex: 0,
          totalCount: 3,
        ),
      ));

      expect(find.byType(OptionTile), findsNWidgets(3));
      expect(find.text('Earth'), findsOneWidget);
      expect(find.text('Mars'), findsOneWidget);
      expect(find.text('Jupiter'), findsOneWidget);
      await flushAnimations(tester);
    });

    testWidgets('renders N options for a 5-option quiz without code changes',
        (tester) async {
      // Use a generous viewport so the card has room for 5 options +
      // header + progress pill + result row without overflowing.
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final q = QuizDto.fromJson({
        'question': 'Pick an odd number',
        'options': ['One', 'Two', 'Three', 'Four', 'Five'],
        'answer': 'Three',
      }).toDomain();

      await tester.pumpWidget(host(
        QuizCard(
          question: q,
          onAnswer: (_) {},
          currentIndex: 0,
          totalCount: 5,
        ),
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
          currentIndex: 0,
          totalCount: 4,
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
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: QuizCard(
              question: q,
              onAnswer: (v) => container
                  .read(quizControllerProvider.notifier)
                  .markWrong(v),
              currentIndex: 0,
              totalCount: 4,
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

    testWidgets('progress pill reflects current/total', (tester) async {
      final q = QuizDto.fromJson({
        'question': 'q',
        'options': ['a', 'b'],
        'answer': 'a',
      }).toDomain();

      await tester.pumpWidget(host(
        QuizCard(
          question: q,
          onAnswer: (_) {},
          currentIndex: 2,
          totalCount: 4,
        ),
      ));

      // 3rd question out of 4 — hard-coded English fallback is fine here,
      // it tests the widget shape independent of localization lookups.
      expect(find.text('Question 3 of 4'), findsOneWidget);
      await flushAnimations(tester);
    });
  });
}
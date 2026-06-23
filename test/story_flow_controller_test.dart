import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:peblo_story_buddy/core/errors/error_messages.dart';
import 'package:peblo_story_buddy/core/errors/story_failure.dart';
import 'package:peblo_story_buddy/features/story_buddy/data/repositories/story_repository.dart';
import 'package:peblo_story_buddy/features/story_buddy/domain/entities/quiz.dart';
import 'package:peblo_story_buddy/features/story_buddy/domain/entities/story.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/providers/quiz_provider.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/providers/story_provider.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/providers/tts_providers.dart';
import 'package:peblo_story_buddy/services/tts_service.dart';

class _FakeRepo implements StoryRepository {
  _FakeRepo(this._story);
  final Story _story;
  int callCount = 0;

  @override
  Future<Story> fetchCurrentStory(Locale locale) async {
    callCount++;
    return _story;
  }
}

Story _storyWithAnswers(List<String> answers) => Story(
      title: 't',
      body: 'b',
      quizzes: answers
          .map((a) => QuizQuestion(
                question: 'q for $a',
                options: const ['a', 'b'],
                answer: a,
              ))
          .toList(growable: false),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock the TTS channel so configuration succeeds.
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async => null,
    );
  });

  group('StoryFlowController', () {
    test('answer() routes correct options to QuizCorrect (not final)',
        () async {
      final repo = _FakeRepo(_storyWithAnswers(['a', 'b']));
      final container = ProviderContainer(overrides: [
        storyRepositoryProvider.overrideWithValue(repo),
        ttsServiceProvider.overrideWith((_) => TtsService()),
      ]);
      addTearDown(container.dispose);

      await container.read(storyProvider.future);

      final notifier = container.read(storyFlowProvider.notifier);
      notifier.answer('a');

      final state = container.read(quizControllerProvider);
      expect(state, isA<QuizCorrect>());
      expect((state as QuizCorrect).isFinal, isFalse);
      expect(container.read(storyFlowProvider).allComplete, isFalse);
    });

    test('answer() routes wrong options to QuizWrong', () async {
      final repo = _FakeRepo(_storyWithAnswers(['a']));
      final container = ProviderContainer(overrides: [
        storyRepositoryProvider.overrideWithValue(repo),
        ttsServiceProvider.overrideWith((_) => TtsService()),
      ]);
      addTearDown(container.dispose);

      await container.read(storyProvider.future);

      final notifier = container.read(storyFlowProvider.notifier);
      notifier.answer('b');
      final state = container.read(quizControllerProvider);
      expect(state, isA<QuizWrong>());
      expect((state as QuizWrong).selected, 'b');
    });

    test('correctly answering all 4 questions marks allComplete', () async {
      final repo = _FakeRepo(_storyWithAnswers(['a', 'b', 'c', 'd']));
      final container = ProviderContainer(overrides: [
        storyRepositoryProvider.overrideWithValue(repo),
        ttsServiceProvider.overrideWith((_) => TtsService()),
      ]);
      addTearDown(container.dispose);

      await container.read(storyProvider.future);

      final notifier = container.read(storyFlowProvider.notifier);
      notifier.answer('a');
      notifier.advanceQuestion();
      notifier.answer('b');
      notifier.advanceQuestion();
      notifier.answer('c');
      notifier.advanceQuestion();
      notifier.answer('d');

      expect(container.read(storyFlowProvider).allComplete, isTrue);
      final state = container.read(quizControllerProvider);
      expect(state, isA<QuizCorrect>());
      expect((state as QuizCorrect).isFinal, isTrue);
    });

    test('advanceQuestion stops at the last index', () async {
      final repo = _FakeRepo(_storyWithAnswers(['a', 'b']));
      final container = ProviderContainer(overrides: [
        storyRepositoryProvider.overrideWithValue(repo),
        ttsServiceProvider.overrideWith((_) => TtsService()),
      ]);
      addTearDown(container.dispose);

      await container.read(storyProvider.future);
      final notifier = container.read(storyFlowProvider.notifier);

      notifier.answer('a'); // currentIndex 0, not final
      expect(notifier.advanceQuestion(), isTrue); // 0 -> 1
      notifier.answer('b'); // currentIndex 1, isFinal
      expect(notifier.advanceQuestion(), isFalse); // can't go past
      expect(container.read(storyFlowProvider).questionIndex, 1);
    });

    test('categorizeError maps FormatException to ErrorCategory.generic',
        () {
      expect(
        categorizeError(const FormatException('boom')),
        ErrorCategory.generic,
      );
    });

    // BUG-006 fix: a TimeoutException resolves to its own category so the
    // UI can show a "slow network" message distinct from a generic
    // "something went wrong" message.
    test('categorizeError maps TimeoutException to ErrorCategory.timeout',
        () {
      expect(
        categorizeError(TimeoutException('slow')),
        ErrorCategory.timeout,
      );
    });

    test('categorizeError maps TtsFailure to ErrorCategory.noTts', () {
      expect(categorizeError(const TtsFailure()), ErrorCategory.noTts);
    });
  });
}
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:peblo_story_buddy/core/errors/error_messages.dart';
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
  Future<Story> fetchCurrentStory() async {
    callCount++;
    return _story;
  }
}

Story _storyWithAnswer(String answer) => Story(
      title: 't',
      body: 'b',
      quiz: QuizQuestion(
        question: 'q',
        options: const ['a', 'b'],
        answer: answer,
      ),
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
    test('answer() routes correct options to QuizCorrect', () async {
      final repo = _FakeRepo(_storyWithAnswer('a'));
      final container = ProviderContainer(overrides: [
        storyRepositoryProvider.overrideWithValue(repo),
        ttsServiceProvider.overrideWith((_) => TtsService()),
      ]);
      addTearDown(container.dispose);

      await container.read(storyProvider.future);

      final notifier = container.read(storyFlowProvider.notifier);
      notifier.answer('a');
      expect(container.read(quizControllerProvider), isA<QuizCorrect>());
    });

    test('answer() routes wrong options to QuizWrong', () async {
      final repo = _FakeRepo(_storyWithAnswer('a'));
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

    test('friendlyErrorMessage maps FormatException to the kid message',
        () {
      expect(
        friendlyErrorMessage(const FormatException('boom')),
        contains('Story Buddy is resting'),
      );
    });

    test('friendlyErrorMessage maps TimeoutException to the kid message',
        () {
      expect(
        friendlyErrorMessage(TimeoutException('slow')),
        contains('Story Buddy is resting'),
      );
    });
  });
}
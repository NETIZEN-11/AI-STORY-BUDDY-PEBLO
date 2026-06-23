// ignore_for_file: depend_on_referenced_packages
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fake_async/fake_async.dart';

import 'package:peblo_story_buddy/features/story_buddy/data/repositories/story_repository.dart';
import 'package:peblo_story_buddy/features/story_buddy/domain/entities/story.dart';
import 'package:peblo_story_buddy/features/story_buddy/domain/entities/quiz.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/providers/locale_provider.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/providers/quiz_provider.dart';
import 'package:peblo_story_buddy/features/story_buddy/presentation/providers/story_provider.dart';
import 'package:peblo_story_buddy/services/base_tts_service.dart';
import 'package:peblo_story_buddy/services/tts_service.dart';

/// BUG-QUIZ-GEN regression tests.
///
/// These exercise the failure modes where the TTS engine either
/// errors out or fails silently — both of which previously left the
/// user stuck looking at a "Reading..." spinner with no quiz card
/// ever appearing.

class _FakeRepo implements StoryRepository {
  _FakeRepo(this._story);
  final Story _story;

  @override
  Future<Story> fetchCurrentStory(Locale locale) async {
    return _story;
  }
}

Story _storyOf(String body) => Story(
      title: 't',
      body: body,
      quizzes: const [
        QuizQuestion(
          question: 'q1',
          options: ['a', 'b'],
          answer: 'a',
        ),
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Provide a mock TTS channel so the TtsService constructor finishes
  // configuring itself (we replace the service per-test where needed).
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async => null,
    );
  });

  group('Quiz generation when TTS fails', () {
    test(
        'BUG-QUIZ-MANUAL: manualShowQuiz() clears the error message so '
        'the user sees only the quiz, not the error banner', () async {
      // TTS speak() throws PlatformException so the controller's
      // error handler flips state to TtsStatus.error with
      // kFriendlyErrorKey.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('flutter_tts'),
        (call) async {
          if (call.method == 'speak') {
            throw PlatformException(code: 'not_available', message: 'no tts');
          }
          return null;
        },
      );

      final repo = _FakeRepo(_storyOf('short body'));
      final container = ProviderContainer(overrides: [
        storyRepositoryProvider.overrideWithValue(repo),
        initialLocaleProvider.overrideWith((_) async => const Locale('en')),
      ]);
      addTearDown(container.dispose);

      await container.read(storyProvider.future);
      final flow = container.read(storyFlowProvider.notifier);

      // Start the story — speak() will throw, controller flips to error.
      await flow.startStory();
      expect(container.read(storyFlowProvider).errorMessage, isNotNull,
          reason: 'startStory should surface an error when speak() throws');
      expect(container.read(storyFlowProvider).showQuiz, isFalse);

      // User taps "Take Quiz" — escape hatch.
      flow.manualShowQuiz();
      expect(container.read(storyFlowProvider).showQuiz, isTrue);
      // BUG-QUIZ-MANUAL fix: the error message must also clear so the
      // error banner doesn't render alongside the quiz card.
      expect(container.read(storyFlowProvider).errorMessage, isNull);
    });

    test(
        'BUG-QUIZ-MANUAL: manualShowQuiz() is idempotent on a clean state',
        () async {
      final repo = _FakeRepo(_storyOf('body'));
      final container = ProviderContainer(overrides: [
        storyRepositoryProvider.overrideWithValue(repo),
        initialLocaleProvider.overrideWith((_) async => const Locale('en')),
      ]);
      addTearDown(container.dispose);

      await container.read(storyProvider.future);
      final flow = container.read(storyFlowProvider.notifier);

      flow.manualShowQuiz();
      final firstState = container.read(storyFlowProvider);
      expect(firstState.showQuiz, isTrue);

      // Second call should be a no-op (state object identity check).
      flow.manualShowQuiz();
      final secondState = container.read(storyFlowProvider);
      expect(identical(firstState, secondState), isTrue,
          reason: 'second manualShowQuiz on already-shown quiz should '
              'not produce a new state object');
    });

    test(
        'BUG-QUIZ-MANUAL: manualShowQuiz() from a clean idle state flips '
        'showQuiz to true even without any prior speak',
        () async {
      final repo = _FakeRepo(_storyOf('body'));
      final container = ProviderContainer(overrides: [
        storyRepositoryProvider.overrideWithValue(repo),
        initialLocaleProvider.overrideWith((_) async => const Locale('en')),
      ]);
      addTearDown(container.dispose);

      await container.read(storyProvider.future);
      final flow = container.read(storyFlowProvider.notifier);

      // Pure cold start — never started the story.
      expect(container.read(storyFlowProvider).showQuiz, isFalse);

      flow.manualShowQuiz();
      expect(container.read(storyFlowProvider).showQuiz, isTrue);
    });
  });

  group('BUG-WATCHDOG-CAP: watchdog fires within 60s even for long poems', () {
    /// Stub TTS that hangs in speak() forever and never fires a
    /// completion handler — simulates Samsung / MIUI silently failing
    /// `setLanguage('hi-IN')` when no Hindi voice is installed.
    class _HangingTts implements BaseTtsService {
      _HangingTts() : status = ValueNotifier(TtsStatus.idle);

      @override
      final ValueNotifier<TtsStatus> status;

      @override
      Future<bool> get ready async => true;

      @override
      bool get isConfigured => true;

      @override
      Future<void> dispose() async {
        status.dispose();
      }

      @override
      Future<bool> setLocale(String? bcp47) async {
        return true;
      }

      @override
      Future<void> speak(String text) async {
        // Drive the notifier to `playing` to mimic a real engine, then
        // hang without ever firing the completion handler.
        status.value = TtsStatus.playing;
        // Use a real Future.delayed(very long) but inside fakeAsync
        // this never elapses.
        await Future<void>.delayed(const Duration(days: 1));
      }

      @override
      Future<void> stop() async {}
    }

    test('quiz surfaces within 60s when speak() hangs (was 165s before)',
        () {
      // The regression: a 137-word poem × 3× multiplier → 165s
      // watchdog. A child user gives up long before then. The fix
      // caps the watchdog at 60s.
      fakeAsync((async) {
        // Build a 137-word poem (the size of our actual EN poem).
        final longBody = List<String>.filled(137, 'word').join(' ');
        final repo = _FakeRepo(_storyOf(longBody));

        final tts = _HangingTts();
        final container = ProviderContainer(overrides: [
          storyRepositoryProvider.overrideWithValue(repo),
          initialLocaleProvider.overrideWith((_) async => const Locale('en')),
          ttsServiceProvider.overrideWithValue(tts),
        ]);
        addTearDown(container.dispose);

        async.flushMicrotasks();
        // Seed the story future so startStory doesn't re-fetch under
        // fakeAsync's hung event loop.
        container.read(storyProvider.future);
        async.flushMicrotasks();

        final flow = container.read(storyFlowProvider.notifier);
        // Fire-and-forget startStory — it awaits our hanging speak().
        // ignore: unawaited_futures
        flow.startStory();

        // Advance into the loading state and drive any pending
        // microtasks.
        async.elapse(const Duration(milliseconds: 500));
        expect(container.read(storyFlowProvider).audio,
            anyOf(TtsStatus.loading, TtsStatus.playing));

        // 30s — well under the 60s cap, well over the previous 60s
        // minimum (165s for this word count under 3×). The quiz MUST
        // NOT have surfaced yet — engine is still nominally playing.
        async.elapse(const Duration(seconds: 30));
        expect(container.read(storyFlowProvider).showQuiz, isFalse,
            reason: 'engine still appears to be playing at 30s; '
                'watchdog should not have fired');

        // Now jump past the 60s cap. Watchdog fires; quiz surfaces.
        async.elapse(const Duration(seconds: 31));
        expect(container.read(storyFlowProvider).showQuiz, isTrue,
            reason: 'BUG-WATCHDOG-CAP fix: stuck engine should be '
                'rescued by 60s watchdog, not 165s');
        expect(container.read(storyFlowProvider).audio, TtsStatus.completed);
      });
    });
  });
}
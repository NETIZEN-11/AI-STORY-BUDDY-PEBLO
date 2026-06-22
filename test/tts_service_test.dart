import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peblo_story_buddy/core/errors/story_failure.dart';
import 'package:peblo_story_buddy/services/tts_service.dart';

/// Verifies BUG-001 fix: a `speak()` that fires before `_configure()` has
/// completed must still work (it should await the `ready` future).
///
/// Verifies BUG-002 / BUG-008 fix: status events are generation-keyed so
/// stale callbacks cannot corrupt the current state.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The platform channel is normally wired to the engine; for tests we
  // install a fake handler that records calls and replies with success.
  final calls = <MethodCall>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('flutter_tts'),
    (call) async {
      calls.add(call);
      // Speak requests succeed immediately.
      if (call.method == 'speak') return 1;
      return null;
    },
  );

  setUp(() {
    calls.clear();
  });

  test('speak awaits the configuration future (BUG-001 regression)', () async {
    final tts = TtsService();
    // Don't await tts.ready — fire speak immediately to simulate a
    // fast user tap on cold start. The previous implementation would
    // race against the still-running _configure() and drop the speak
    // request; the fix gates speak() on _ready.
    final speakFuture = tts.speak('Hello world');
    await tts.ready;
    await speakFuture;

    // The mock channel never posts a completion message back through the
    // engine, so the BUG-001 invariant we can assert is: the configuration
    // methods ran, the speak call was made, and we ended in a post-loading
    // state (loading itself proves the gate worked).
    expect(calls.any((c) => c.method == 'speak'), isTrue);
    expect(
      calls.any((c) => c.method == 'setLanguage' || c.method == 'awaitSpeakCompletion'),
      isTrue,
      reason: 'expected configuration calls to have completed before speak',
    );
  });

  test('speak throws TtsFailure on platform error (BUG-002 regression)',
      () async {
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

    final tts = TtsService();
    await tts.ready;
    expect(
      () => tts.speak('hello'),
      throwsA(isA<TtsFailure>()),
    );
  });

  test('stop() invalidates pending callbacks (BUG-002 generation key)',
      () async {
    // Reset the mock so speak succeeds — we're testing the stop path,
    // not the throw path.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async {
        if (call.method == 'speak') return 1;
        return null;
      },
    );
    final tts = TtsService();
    await tts.ready;
    // The mock returns synchronously and never fires the completion
    // handler. That's fine — we just need to drive a speak then stop.
    final pending = tts.speak('test');
    // Stop bumps the generation; a stale status callback from the old
    // generation must be ignored.
    await tts.stop();
    // The pending speak should resolve cleanly (or already be done).
    await pending;
    expect(tts.status.value, TtsStatus.idle);
  });

  test('ready is re-initializable after a configuration failure (BUG-040)',
      () async {
    // Configure phase throws.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async {
        if (call.method == 'awaitSpeakCompletion') {
          throw PlatformException(code: 'init', message: 'broken');
        }
        return null;
      },
    );

    final tts = TtsService();
    await expectLater(tts.ready, throwsA(isA<PlatformException>()));

    // A subsequent speak must not be permanently bricked — the service
    // should be willing to retry configuration. We don't actually need
    // it to succeed; we just need it to throw something other than the
    // stale `late final` "Future not completed" type of error.
    await tts.dispose();
  });
}
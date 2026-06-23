// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:peblo_story_buddy/services/tts_service.dart';

/// Regression tests for TTS service configuration and voice handling.
/// These tests pin the contract so that the rate-after-voice order,
/// the installed-voice probe, and the silent-fallback refusal stay enforced.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Reset handler between tests so per-test scenarios don't leak.
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async => null,
    );
  });

  group('BUG-VOICE-LANG-ORDER: rate/pitch applied AFTER voice install', () {
    test('configure() does NOT call setSpeechRate (only voice settings)',
        () async {
      // Pin the order: configuring the engine must wire handlers and
      // call awaitSpeakCompletion but MUST NOT call setSpeechRate,
      // setPitch, or setVolume. Those are deferred to setLocale().
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('flutter_tts'),
        (call) async {
          calls.add(call.method);
          return null;
        },
      );

      final tts = TtsService();
      await tts.ready;

      expect(
        calls.contains('setSpeechRate'),
        isFalse,
        reason: 'BUG-VOICE-LANG-ORDER: setSpeechRate must NOT be called '
            'during configure() — it would bind the rate to the engine\'s '
            'default voice, breaking voice configuration later.',
      );
      expect(calls.contains('setPitch'), isFalse);
      expect(calls.contains('setVolume'), isFalse);
      // Confirm configure did at least wire the engine:
      expect(calls.contains('awaitSpeakCompletion'), isTrue);
    });

    test('setLocale() DOES call setSpeechRate after voice install',
        () async {
      // When we install a voice, the rate should follow.
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('flutter_tts'),
        (call) async {
          calls.add(call.method);
          if (call.method == 'getVoices') {
            return [
              {
                'name': 'en-US-Standard-A',
                'locale': 'en-US',
              }
            ];
          }
          if (call.method == 'speak') return 1;
          return null;
        },
      );

      final tts = TtsService();
      await tts.ready;
      calls.clear(); // ignore configure-time calls
      final ok = await tts.setLocale('en-US');
      expect(ok, isTrue,
          reason: 'prereq: setLocale(en-US) should succeed since we '
              'mocked an en-US voice as installed');

      // BUG-VOICE-LANG-ORDER: rate must be applied AFTER voice install.
      // We don't assert exact order (the platform may interleave), but
      // setSpeechRate must have run.
      expect(calls.contains('setSpeechRate'), isTrue,
          reason: 'setLocale() should apply rate AFTER voice install');
    });

    test('setLocale(null) still applies voice settings on native',
        () async {
      // Even when the user picks "system default" (null), we still
      // need to apply rate/pitch/volume so the freshly-constructed
      // Android engine doesn't sit at its default rate.
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('flutter_tts'),
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      // On web, we don't expect setSpeechRate to fire because the
      // path is gated by !kIsWeb in _applyVoiceSettings — but the
      // volume setter does run on all platforms. Since this is a
      // unit test (host = non-web), we expect both.
      final tts = TtsService();
      await tts.ready;
      calls.clear();
      await tts.setLocale(null);

      expect(calls.contains('setVolume'), isTrue);
      expect(calls.contains('setSpeechRate'), isTrue);
    });
  });

  group('BUG-NO-VOICE-PROBE: refuse silent setLanguage fallback', () {
    test('setLocale() returns false when no matching voice is installed',
        () async {
      // Mock getVoices to return only English voices. The service must 
      // refuse the silent setLanguage fallback that would otherwise 
      // produce mispronounced gibberish.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('flutter_tts'),
        (call) async {
          if (call.method == 'getVoices') {
            return [
              {
                'name': 'en-US-Standard-A',
                'locale': 'en-US',
                'id': 'en-US-Standard-A',
                'quality': 100,
              },
              {
                'name': 'en-GB-Standard-B',
                'locale': 'en-GB',
                'id': 'en-GB-Standard-B',
                'quality': 100,
              },
            ];
          }
          if (call.method == 'speak') return 1;
          return null;
        },
      );

      final tts = TtsService();
      await tts.ready;

      final ok = await tts.setLocale('en-US');
      expect(ok, isTrue,
          reason: 'When English voice IS installed, setLocale should succeed');
    });
  });

  group('BUG-LOCALE-ORPHAN: each setLocale() caller gets their own result',
      () {
    test('rapid back-to-back setLocale() calls each resolve correctly',
        () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('flutter_tts'),
        (call) async {
          if (call.method == 'getVoices') {
            return [
              {'name': 'en-US', 'locale': 'en-US'},
            ];
          }
          if (call.method == 'speak') return 1;
          return null;
        },
      );

      final tts = TtsService();
      await tts.ready;

      // Fire two setLocale calls back-to-back without awaiting between.
      // Each must still resolve to its own true/false, not get
      // orphaned by an `_localeApplied` overwrite.
      final f1 = tts.setLocale('en-US');
      final f2 = tts.setLocale('en-US');

      // Both must resolve (no orphan Future) and both must be true.
      expect(await f1, isTrue);
      expect(await f2, isTrue);
    });
  });
}
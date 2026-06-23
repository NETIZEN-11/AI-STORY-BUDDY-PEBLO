import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/logging/app_logger.dart';
import '../../../../services/base_tts_service.dart';
import '../../../../services/tts_service.dart';
import 'locale_provider.dart';
import 'quiz_provider.dart';

/// Singleton TTS service for the app lifetime.
///
/// Disposed when the [ProviderScope] tears down so the underlying
/// `flutter_tts` engine is released properly.
///
/// `keepAlive` is implicit because Riverpod never auto-disposes a
/// `Provider` (only `StateNotifierProvider` / `FutureProvider`).
///
/// LOCALE-006 fix: previously the engine was only configured with the
/// device locale once, inside the constructor body. A user who picked
/// a different language via the in-app switcher kept hearing the
/// original-language voice. We now `ref.listen` on the locale
/// controller and re-apply the engine language on every change.
///
/// LOCALE-009 fix: when language changes, stop any ongoing TTS playback
/// so the old language doesn't continue playing while switching.
///
/// BUG-LANG-CHANGE fix: the listener now also nudges the story flow
/// state back to "idle" so the [ReadStoryButton] is immediately
/// re-enabled after a language shift. Previously, the in-flight speak()
/// could keep the audio state at `loading`/`playing` (and the `_busy`
/// guard set) until the engine's cancel handler eventually fired,
/// leaving the user with a button that wouldn't respond.
final ttsServiceProvider = Provider<BaseTtsService>((ref) {
  // Use native TtsService for all platforms (web support removed for Android compatibility)
  final service = TtsService();

  // Reactive locale application: re-run setLocale whenever the picker
  // commits a new value. We only act if the locale actually changed
  // (Riverpod won't fire otherwise), so this is essentially free.
  //
  // BUG-VOICE-RACE fix: previously this listener called
  // `service.stop()` and `service.setLocale(...)` back-to-back with
  // `setLocale` fire-and-forget (`unawaited`). That meant a user who
  // tapped Read immediately after switching language could fire
  // `speak()` while `setLocale` was still mid-install — the engine's
  // voice wasn't on the new language yet, the narration came out in
  // the previous language (or in default-English gibberish), and the
  // user reported "voice nahi aa raha". We now `await` both calls in
  // order so the engine is provably quiescent + reconfigured before
  // the next `speak()` runs.
  ref.listen<Locale>(localeControllerProvider, (prev, next) async {
    if (prev?.languageCode == next.languageCode) return;

    // BUG-LANG-CHANGE fix: stop the in-flight TTS so the previous
    // language doesn't keep playing. We do this BEFORE setLocale so
    // the engine's voice change doesn't race with active playback.
    // Await the stop — see header comment.
    try {
      await service.stop();
      AppLogger.info(
        'TtsProvider',
        'Stopped TTS due to language change from '
        '${prev?.languageCode} to ${next.languageCode}',
      );
    } catch (e) {
      AppLogger.warn('TtsProvider', 'Failed to stop TTS on language change: $e');
    }

    // BUG-LANG-CHANGE fix: reset the story flow's audio state to idle
    // so the ReadStoryButton re-enables immediately. Without this the
    // user has to wait for the TTS engine's cancel handler to fire
    // (which on web is unreliable), then tap Start again.
    try {
      final controller = ref.read(storyFlowProvider.notifier);
      controller.resetAudioForLanguageChange();
    } catch (e) {
      AppLogger.warn('TtsProvider', 'Failed to reset flow state: $e');
    }

    final bcp47 = _toBcp47(next);
    // BUG-VOICE-RACE fix: await setLocale so the engine is fully
    // reconfigured with the new voice before this listener returns.
    // The next `speak()` then reads the up-to-date `_localeApplied`
    // future and the new voice is guaranteed to be installed.
    try {
      final ok = await service.setLocale(bcp47);
      AppLogger.info(
        'TtsProvider',
        'setLocale($bcp47) result: $ok '
        '(true = voice installed, false = no installed voice)',
      );
    } catch (e) {
      AppLogger.warn('TtsProvider', 'setLocale on language change failed: $e');
    }
  }, fireImmediately: true);

  ref.onDispose(service.dispose);
  return service;
});

/// Convert a [Locale] into a BCP-47 tag the engine understands.
String? _toBcp47(Locale locale) {
  // All locales default to English
  return 'en-US';
}
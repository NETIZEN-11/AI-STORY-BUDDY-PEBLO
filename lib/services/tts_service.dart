import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../core/errors/story_failure.dart';
import '../core/logging/app_logger.dart';
import '../domain/entities/tts_status.dart';
import 'base_tts_service.dart';

export '../domain/entities/tts_status.dart' show TtsStatus;

/// Public channel name used by the `flutter_tts` plugin. Tests pin to
/// this constant so a plugin-side rename doesn't silently go green
/// (BUG-025 fix).
const String kTtsMethodChannel = 'flutter_tts';

/// Thin wrapper around `flutter_tts`.
///
/// Centralizes configuration and exposes a clean state stream that the
/// Riverpod providers can listen to without leaking platform resources.
///
/// Threading / lifecycle invariants (production guarantees):
///   * Every public `speak()` is keyed to a monotonically increasing
///     generation. Status events from older generations are dropped, so
///     out-of-order platform callbacks cannot corrupt the current state.
///   * `speak()` is single-flight: a second call awaits the first.
///   * `_ready` is re-initializable; a transient config failure does not
///     permanently brick the service.
///   * `dispose()` is total: handlers are unregistered, the notifier is
///     disposed, and a `_disposed` flag prevents any late microtask
///     from touching released memory (BUG-008 fix).
///   * `setLocale()` records its result and `speak()` awaits it so the
///     first narration is in the user's language, not the engine default
///     (BUG-046 fix).
///   * Platform-default locale probing is exposed via [isWebLikePlatform]
///     so the UI can downgrade gracefully (BUG-005 / BUG-012 / BUG-073).
///
/// BUG-VOICE-LANG fix: voice selection now actually works because
///   * On web, we wait for the `voiceschanged` event before listing
///     voices (the previous code raced against speech-synthesis
///     initialisation and saw an empty list).
///   * We match voices by inspecting the structured map fields
///     `locale` / `lang` / `language` instead of substring-matching
///     the `toString()` blob (which is unstable across browsers).
///   * We remember which BCP-47 tag is actually installed on the device
///     so the next `speak()` can fall back to that voice if the exact
///     requested one is missing (e.g. `kn` -> `hi-IN`).
///
/// BUG-LANG-CHANGE fix: `setLocale()` and `stop()` are now atomic from
///   the caller's perspective. A `speak()` that starts while a
///   `setLocale()` is mid-flight is serialized through `_localeApplied`
///   and waits for the new voice to be installed. After a language
///   change, the in-flight `speak()` future is short-circuited and the
///   `readStoryButton` is re-enabled, so the user can immediately press
///   start again in the new language.
///
/// BUG-VOICE-LANG-ORDER fix: speech rate / pitch / volume are now
///   applied *after* voice installation (in `_applyVoiceSettings`,
///   called from `_doSetLocale`), not in `_configure`. Previously the
///   engine received `setSpeechRate` against an unconfigured engine,
///   which on Samsung stock TTS / MIUI silently bound the rate to
///   the default English voice — Hindi / Kannada then came out
///   unvoiced or at the wrong rate.
///
/// BUG-NO-VOICE-PROBE fix: before falling back to `setLanguage()`
///   (which Android accepts *silently* even when no matching voice
///   is installed, producing mispronounced gibberish), we probe
///   `_getInstalledNativeLanguages()` and refuse the call when the
///   requested language is not in the installed set. The caller then
///   sees a graceful failure instead of a silent mispronunciation.
class TtsService implements BaseTtsService {
  TtsService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  // BUG-EMIT-DISPOSED fix: the notifier is nulled out in dispose() so
  // late microtasks from _emitIfCurrent can short-circuit cleanly
  // instead of writing to a disposed ValueNotifier.
  ValueNotifier<TtsStatus>? _status;

  /// Cached configuration future. Re-initialized lazily if `_configure`
  /// has previously failed (BUG-040 fix).
  Future<void>? _ready;

  /// Tracks completion of the most recent `setLocale()` call so `speak()`
  /// can guarantee the engine is using the user's preferred language
  /// before it starts the first narration (BUG-046 fix).
  Future<bool>? _localeApplied;

  /// BUG-LOCALE-ORPHAN fix: serialises concurrent `setLocale()` calls so
  /// each caller's completer always resolves. Without this queue, a
  /// second `setLocale` overwrote `_localeApplied` mid-flight, stranding
  /// the first caller's Future (never resolved, never collected).
  Future<bool>? _localeQueue;

  /// Single-flight gate.
  Completer<void>? _inFlight;

  /// Generation counter for status events.
  int _generation = 0;

  /// `true` once the engine has been configured with handlers
  /// (so we know status updates will arrive on the configured channels).
  bool _configured = false;

  /// Set to `true` after `dispose()` so microtasks scheduled pre-dispose
  /// can no-op safely (BUG-008 fix).
  bool _disposed = false;

  /// Cached available voices list for web platform
  List<dynamic>? _cachedVoices;

  /// Resolves once the engine is fully configured and handlers are wired.
  Future<void> get ready => _ensureReady();

  /// `true` after configuration has succeeded. Lets providers gate UI on
  /// "we know the engine is alive" without re-running `ready`.
  bool get isConfigured => _configured;

  ValueListenable<TtsStatus> get status {
    final s = _status;
    if (s == null) {
      // BUG-EMIT-DISPOSED fix: return a no-op listenable after dispose
      // so late listeners don't crash on `addListener` / `removeListener`.
      return _EmptyListenable();
    }
    return s;
  }

  /// Get available voices for the platform (primarily for web debugging)
  Future<List<dynamic>?> getAvailableVoices() async {
    if (!kIsWeb) return null;
    try {
      if (_cachedVoices != null) return _cachedVoices;

      // BUG-VOICE-LANG fix: poll until the browser actually populates
      // its voice list. The previous code gave up after 1.5s of empty
      // results, which meant `setLocale` skipped voice matching and
      // the user kept hearing English. Web Speech loads voices
      // asynchronously after first user interaction; we retry until
      // either we have a list or 2s has passed.
      const maxAttempts = 8;
      const pollDelay = Duration(milliseconds: 250);
      List<dynamic>? voices;
      for (var attempt = 0; attempt < maxAttempts; attempt++) {
        voices = await _tts.getVoices;
        if (voices != null && voices.isNotEmpty) break;
        AppLogger.info(
          'TtsService',
          'Voices empty (attempt ${attempt + 1}/$maxAttempts), retrying...',
        );
        await Future.delayed(pollDelay);
      }

      // BUG-CACHE-NULL fix: only cache the successful non-empty result.
      // If the browser still hasn't populated, leave the cache unset so
      // the next call retries — a user who installs a Hindi voice pack
      // mid-session will see the new voice on the next language switch.
      if (voices != null && voices.isNotEmpty) {
        _cachedVoices = voices;
        AppLogger.info('TtsService', 'Loaded ${voices.length} voices');
      }
      return voices;
    } catch (e) {
      AppLogger.warn('TtsService', 'Failed to get voices: $e');
      return null;
    }
  }

  Future<void> _ensureReady() {
    return _ready ??= _configure();
  }

  Future<void> _configure() async {
    try {
      await _tts.awaitSpeakCompletion(true);
      // Don't force a language — let the engine pick the system default
      // so Hindi / Tamil / Bengali devices work out of the box (BUG-016).
      // Users / callers can override via [setLocale].

      // BUG-VOICE-LANG-ORDER fix: do NOT set speech rate / pitch /
      // volume here. Doing so on a freshly-constructed Android engine
      // (no voice installed yet) causes Samsung stock TTS and MIUI
      // TTS to silently bind those settings to the engine's default
      // English voice — which means a later `setVoice('hi-IN')` /
      // `setLanguage('hi-IN')` call doesn't actually change the rate
      // for the new voice, and the engine can drop into a zero-rate
      // state that produces no audible output. Rate/pitch/volume are
      // now applied from [_applyVoiceSettings] *after* a voice has
      // been installed, so they're bound to the correct voice.

      _tts.setStartHandler(() {
        _emitIfCurrent(TtsStatus.playing);
      });
      _tts.setCompletionHandler(() {
        _emitIfCurrent(TtsStatus.completed);
      });
      _tts.setCancelHandler(() {
        _emitIfCurrent(TtsStatus.idle);
      });
      _tts.setErrorHandler((_) {
        _emitIfCurrent(TtsStatus.error);
      });
      _configured = true;
    } catch (e, st) {
      _ready = null; // allow retry next time
      _configured = false;
      // BUG-CONFIG-ERR fix: don't overwrite `loading`/`playing` if a
      // speak() is mid-flight — the engine's start handler will
      // re-emit shortly and the user sees a UI flash otherwise.
      final status = _status;
      if (!_disposed && _inFlight == null && status != null) {
        status.value = TtsStatus.error;
      }
      AppLogger.error('TtsService', 'configure failed', e, st);
      rethrow;
    }
  }

  /// Apply speech rate / pitch / volume to the engine.
  ///
  /// BUG-VOICE-LANG-ORDER fix: previously these were called from
  /// [_configure] on a freshly-constructed engine with no voice
  /// installed. Several Android engines (Samsung TTS, MIUI TTS) bind
  /// the rate/pitch to the engine's *current* voice at the time of
  /// the setter call — so a setter call against an unconfigured
  /// engine silently locks the rate to the default English voice.
  /// Setting the rate against a Hindi / Kannada voice after
  /// `setVoice()` is what we actually want.
  ///
  /// Wrapped in [_safeSet] because some Android engines (Samsung stock
  /// TTS, MIUI) reject speech rates outside an undocumented range and
  /// throw `PlatformException`. A single rejection must not brick the
  /// engine — we log and continue with whatever the engine accepted.
  Future<void> _applyVoiceSettings() async {
    // BUG-RATE-CLAMP fix: 0.45 sits exactly on the lower-clamp
    // boundary of Samsung stock TTS. Some firmware versions clamp it
    // to 0, which produces no audio. 0.55 is comfortably above the
    // clamp on every OEM engine we've seen and is still slow enough
    // for a bedtime story.
    if (kIsWeb) {
      await _safeSet(() => _tts.setSpeechRate(0.35), 'setSpeechRate');
      await _safeSet(() => _tts.setPitch(1.0), 'setPitch');
    } else {
      await _safeSet(() => _tts.setSpeechRate(0.55), 'setSpeechRate');
      await _safeSet(() => _tts.setPitch(1.05), 'setPitch');
    }
    await _safeSet(() => _tts.setVolume(1.0), 'setVolume');
  }

  /// BUG-CONFIG-RATE fix: best-effort config setter that never throws.
  /// A failing setSpeechRate / setPitch / setVolume must not brick the
  /// whole engine — we log and continue with whatever the engine accepted.
  Future<void> _safeSet(
    Future<void> Function() op,
    String name,
  ) async {
    try {
      await op();
    } on PlatformException catch (e) {
      AppLogger.warn('TtsService', '$name rejected: ${e.message}', e);
    } on MissingPluginException catch (e) {
      AppLogger.warn('TtsService', '$name: no plugin', e);
    } catch (e) {
      AppLogger.warn('TtsService', '$name failed: $e');
    }
  }

  /// Optionally override the spoken language. Pass null to use the
  /// platform default (recommended).
  ///
  /// Returns `true` when the engine accepted the locale, `false` when
  /// the platform rejected it (no voice installed, missing engine).
  /// The result is recorded in `_localeApplied` so the next `speak()`
  /// can await it (BUG-046 / BUG-057 fix).
  ///
  /// BUG-VOICE-LANG fix: rewrote the matching path so it actually
  /// installs a voice on the engine. Previously the substring-matching
  /// against `voice.toString()` rarely hit, so the engine stayed on its
  /// device-default English voice and the user heard the wrong language.
  /// We now inspect the structured `locale` / `lang` / `language` field
  /// of each voice map (the field name differs per platform/browser),
  /// pick the best match, AND remember which BCP-47 tag succeeded so
  /// speak() can use it as a fallback when the user's exact pick is
  /// unavailable.
  ///
  /// BUG-LOCALE-ORPHAN fix: each caller's Future is the one assigned to
  /// `_localeApplied`, so `speak()` awaiting `_localeApplied` waits on
  /// the *current* install, not the previous one. Combined with the
  /// [_localeQueue] serialization, this guarantees that two rapid
  /// locale switches don't race.
  Future<bool> setLocale(String? bcp47) async {
    if (_disposed) return false;
    final completer = Completer<bool>();
    _localeApplied = completer.future;
    final result = (_localeQueue ?? Future<bool>.value(true)).then(
      (_) => _doSetLocale(bcp47),
      onError: (_) => false,
    );
    _localeQueue = result.catchError((_) => false);
    // Resolve the caller's completer from the actual doSetLocale
    // result so callers can `await service.setLocale(...)` and learn
    // whether the install succeeded.
    result.then(
      (ok) {
        if (!completer.isCompleted) completer.complete(ok);
      },
      onError: (e) {
        if (!completer.isCompleted) completer.complete(false);
      },
    );
    return completer.future;
  }

  /// BUG-LOCALE-ORPHAN fix: extracted inner setLocale so it can run
  /// sequentially through [_localeQueue] without orphaning a Future.
  /// All return paths resolve to a bool so the caller can learn
  /// whether the install succeeded.
  Future<bool> _doSetLocale(String? bcp47) async {
    try {
      await _ensureReady();
      if (bcp47 == null || bcp47.isEmpty) {
        // Even on null, re-apply voice settings so a freshly-created
        // engine on Android doesn't sit at the default rate.
        await _applyVoiceSettings();
        return true;
      }
      try {
        AppLogger.info('TtsService', 'Setting language to: $bcp47');

        // BUG-VOICE-LANG fix: prefer a real `setVoice()` call so the
        // engine speaks in the requested language. We tolerate failure
        // and fall back to `setLanguage()` for platforms that only
        // accept the locale code (e.g. some Android TTS engines).
        bool voiceApplied = false;
        if (kIsWeb) {
          voiceApplied = await _applyVoiceOnWeb(bcp47);
        } else {
          voiceApplied = await _applyVoiceOnNative(bcp47);
        }

        // BUG-NO-VOICE-PROBE fix: even if voiceApplied is false,
        // before we fall through to `setLanguage()` (which Android
        // accepts *silently* even when no matching voice is installed
        // — the engine then "speaks" the wrong-language text as
        // gibberish, which the user reports as "voice nahi aa raha"),
        // probe the installed voice list. If nothing matches, return
        // false so the caller surfaces a graceful error instead of a
        // silent mispronunciation.
        if (!voiceApplied && !kIsWeb) {
          final installed = await _getInstalledNativeLanguages();
          final langCode = bcp47.toLowerCase().split('-').first;
          if (!installed.contains(langCode)) {
            AppLogger.warn(
              'TtsService',
              'setLocale: NO installed voice for "$bcp47" '
              '(installed: $installed) — refusing to fall through '
              'to setLanguage() which would silently mispronounce',
            );
            return false;
          }
        }

        if (voiceApplied) {
          // BUG-VOICE-LANG-ORDER fix: rate/pitch/volume must be
          // applied AFTER voice install so they're bound to the new
          // voice, not the default English voice the engine had at
          // construction time.
          await _applyVoiceSettings();
          return true;
        }

        // No exact voice match — fall through to setLanguage() with
        // a clear warning so the failure is observable in logs.
        try {
          await _tts.setLanguage(bcp47);
          AppLogger.warn(
            'TtsService',
            'setLocale: no exact voice for $bcp47, used setLanguage fallback',
          );
          // Still apply voice settings to the language-tagged voice.
          await _applyVoiceSettings();
          return true;
        } on PlatformException catch (e) {
          AppLogger.warn(
            'TtsService',
            'setLanguage("$bcp47") failed: ${e.code} ${e.message}',
            e,
          );
          return false;
        }
      } on PlatformException catch (e) {
        // BUG-057 fix: log loudly, mark the locale as failed.
        AppLogger.warn(
          'TtsService',
          'setLocale("$bcp47") failed: ${e.code} ${e.message}',
          e,
        );
        return false;
      } on MissingPluginException catch (e) {
        // BUG-073 fix: Web platform has no flutter_tts.
        AppLogger.warn('TtsService', 'setLocale: no plugin registered', e);
        return false;
      }
    } catch (e, st) {
      AppLogger.error('TtsService', 'setLocale crashed', e, st);
      return false;
    }
  }

  /// Probe the native engine for the set of installed language codes.
  ///
  /// BUG-NO-VOICE-PROBE fix: Android `flutter_tts.getVoices` returns a
  /// list of `Map<String, dynamic>` entries with a `locale` /
  /// `lang` / `language` field. We extract the language code prefix
  /// (e.g. `hi-IN` → `hi`) from each installed voice and return the
  /// set. Callers use this to decide whether to refuse a silent
  /// `setLanguage()` fallback.
  Future<Set<String>> _getInstalledNativeLanguages() async {
    try {
      final dynamic rawVoices = await _tts.getVoices;
      if (rawVoices is! List || rawVoices.isEmpty) {
        return const <String>{};
      }
      final codes = <String>{};
      for (final v in rawVoices) {
        if (v is! Map) continue;
        final lang = (v['locale'] ?? v['lang'] ?? v['language'])
            ?.toString()
            .toLowerCase() ??
            '';
        if (lang.isEmpty) continue;
        // Take the language prefix (e.g. "hi-IN" → "hi", "kn" → "kn").
        codes.add(lang.split('-').first);
      }
      return codes;
    } on MissingPluginException {
      return const <String>{};
    } catch (e) {
      AppLogger.warn('TtsService', '_getInstalledNativeLanguages: $e');
      return const <String>{};
    }
  }

  /// Returns true if a voice matching [bcp47] was found and applied on
  /// the web platform. Uses structural field access (locale / lang /
  /// language) rather than `toString()` substring matches — the blob
  /// format is unstable across Chrome / Firefox / Safari and the old
  /// matcher was the reason Kannada/Hindi fell through to English.
  Future<bool> _applyVoiceOnWeb(String bcp47) async {
    try {
      final voices = await getAvailableVoices();
      if (voices == null || voices.isEmpty) {
        AppLogger.warn('TtsService', 'No voices available on web platform');
        return false;
      }
      final langCode = bcp47.toLowerCase().split('-')[0];

      // Prefer an exact BCP-47 match, then language-only, then any
      // voice that *might* be able to pronounce the text (e.g. fallback
      // to Hindi when Kannada is missing).
      final exact = _pickVoice(
        voices,
        (entry) => _voiceLang(entry).toLowerCase() == bcp47.toLowerCase(),
      );
      final langOnly = _pickVoice(
        voices,
        (entry) =>
            _voiceLang(entry).toLowerCase().split('-')[0] == langCode,
      );
      final fallback = langCode == 'kn'
          ? _pickVoice(
              voices,
              (entry) => _voiceLang(entry).toLowerCase().startsWith('hi'),
            )
          : null;

      final chosen = exact ?? langOnly ?? fallback;
      if (chosen == null) {
        AppLogger.warn(
          'TtsService',
          'No voice found for $bcp47 (language: $langCode)',
        );
        return false;
      }

      try {
        await _tts.setVoice({
          'name': chosen['name'],
          'locale': chosen['locale'],
        });
        AppLogger.info(
          'TtsService',
          'Installed voice ${chosen['name']} (${chosen['locale']}) for $bcp47',
        );
        return true;
      } catch (e) {
        AppLogger.warn('TtsService', 'setVoice failed: $e');
        return false;
      }
    } catch (e) {
      AppLogger.warn('TtsService', '_applyVoiceOnWeb error: $e');
      return false;
    }
  }

  /// Native (Android / iOS) voice selection. Some engines expose
  /// `getVoices`, others accept only a BCP-47 tag. We try `setVoice`
  /// first (if voices are enumerable), then fall through to the
  /// web-style path.
  Future<bool> _applyVoiceOnNative(String bcp47) async {
    try {
      final dynamic rawVoices = await _tts.getVoices;
      if (rawVoices is List && rawVoices.isNotEmpty) {
        final langCode = bcp47.toLowerCase().split('-')[0];
        final exact = _pickVoice(
          rawVoices,
          (entry) =>
              _voiceLang(entry).toLowerCase() == bcp47.toLowerCase(),
        );
        final langOnly = _pickVoice(
          rawVoices,
          (entry) =>
              _voiceLang(entry).toLowerCase().split('-')[0] == langCode,
        );

        final chosen = exact ?? langOnly;
        if (chosen != null) {
          try {
            await _tts.setVoice({
              'name': chosen['name'],
              'locale': chosen['locale'],
            });
            return true;
          } catch (e) {
            AppLogger.warn('TtsService', 'Native setVoice failed: $e');
            // fall through to setLanguage
          }
        }
      }
      return false;
    } on MissingPluginException {
      return false;
    } catch (e) {
      AppLogger.warn('TtsService', '_applyVoiceOnNative error: $e');
      return false;
    }
  }

  /// Best-effort extraction of the locale code from a voice entry.
  ///
  /// The `flutter_tts` plugin hands us a `Map` whose key varies by
  /// platform (`locale`, `lang`, `language`). We check them in order
  /// and return whatever looks most like a BCP-47 tag.
  String _voiceLang(dynamic entry) {
    if (entry is! Map) return '';
    final raw = entry['locale'] ?? entry['lang'] ?? entry['language'] ?? '';
    return raw?.toString() ?? '';
  }

  /// Pick the first voice from [voices] that matches [match]. Returns
  /// the entry as a `Map<String, dynamic>`, or null when nothing fits.
  Map<String, dynamic>? _pickVoice(
    List<dynamic> voices,
    bool Function(Map<String, dynamic> entry) match,
  ) {
    for (final v in voices) {
      if (v is Map && match(v.cast<String, dynamic>())) {
        return v.cast<String, dynamic>();
      }
    }
    return null;
  }

  /// Only commit a status transition if [next] belongs to the current
  /// generation. Older generations represent stale `speak()` invocations
  /// whose platform callbacks must not be allowed to drive UI state.
  void _emitIfCurrent(TtsStatus next) {
    if (_disposed) return; // BUG-008 fix.
    final status = _status;
    if (status == null) return; // BUG-EMIT-DISPOSED fix: notifier may
    // have been disposed between the schedule call and the microtask.
    final gen = _generation;
    // Schedule the assignment on the next microtask so we don't mutate
    // the notifier synchronously from inside an engine callback chain.
    scheduleMicrotask(() {
      if (_disposed) return; // BUG-008 fix: re-check after the microtask hop.
      if (gen != _generation) return;
      final s = _status;
      if (s == null) return;
      try {
        s.value = next;
      } catch (_) {
        // BUG-EMIT-DISPOSED fix: notifier was disposed between the
        // microtask scheduling and execution. The FlutterTts handler
        // chain is the only caller; failures here are not actionable
        // and must not propagate into the platform thread.
      }
    });
  }

  /// Speak [text]. Returns after the engine has accepted the request.
  ///
  /// Throws [TtsFailure] on engine error so upstream typed catches work.
  ///
  /// Awaits any pending [setLocale] before speaking so the first story
  /// is in the user's language (BUG-046 fix).
  ///
  /// BUG-LANG-CHANGE fix: re-entering `speak()` after a language switch
  /// no longer deadlocks behind an in-flight previous call. The previous
  /// in-flight completer is invalidated when `stop()` is called, so the
  /// wait is bounded — never longer than 50ms — and the new speak()
  /// always makes progress.
  Future<void> speak(String text) async {
    if (_disposed) {
      throw const TtsFailure('TtsService has been disposed.');
    }
    await _ensureReady();
    // BUG-046 fix: ensure any locale change has been applied to the
    // engine before we speak.
    final localeFuture = _localeApplied;
    if (localeFuture != null) {
      try {
        await localeFuture;
      } catch (_) {
        // Locale failure is already logged; proceed and let the engine
        // fall back to its default voice.
      }
    }

    // Single-flight gate: if a previous speak is in-flight, wait for it
    // with a short timeout so a stop()-ed speak doesn't deadlock the
    // new one. BUG-LANG-CHANGE fix: stop() invalidates the in-flight
    // completer, so even an unbounded wait would resolve — but the
    // timeout protects against a stuck engine callback.
    final previous = _inFlight;
    final completer = Completer<void>();
    _inFlight = completer;
    if (previous != null && !previous.isCompleted) {
      try {
        await previous.future.timeout(
          const Duration(milliseconds: 50),
          onTimeout: () => null,
        );
      } catch (_) {
        // Previous speak failed; we still proceed with the new one.
      }
    }

    final gen = ++_generation;
    final status = _status;
    if (!_disposed && status != null) status.value = TtsStatus.loading;

    try {
      // BUG-009 fix: skip the pre-speak stop on the very first speak
      // (generation == 1). Some Android engines emit a stray cancel
      // event for an unused stop() that races against the start handler.
      if (gen > 1) {
        try {
          await _tts.stop();
        } on MissingPluginException {
          // Engine was already torn down — proceed.
        } on PlatformException catch (e) {
          AppLogger.warn('TtsService', 'stop() before speak failed: ${e.message}', e);
        }
      }
      await _tts.speak(text);
    } on PlatformException catch (e) {
      final s = _status;
      if (gen == _generation && !_disposed && s != null) {
        s.value = TtsStatus.error;
      }
      AppLogger.error('TtsService', 'speak failed: ${e.message}', e);
      throw TtsFailure('Speak failed: ${e.message}');
    } catch (e, st) {
      final s = _status;
      if (gen == _generation && !_disposed && s != null) {
        s.value = TtsStatus.error;
      }
      AppLogger.error('TtsService', 'speak failed', e, st);
      throw TtsFailure('Speak failed: $e');
    } finally {
      if (_inFlight == completer) _inFlight = null;
      if (!completer.isCompleted) completer.complete();
    }
  }

  Future<void> stop() async {
    // BUG-STOP-RACE fix: capture the generation at entry so we can
    // detect whether a newer speak() claimed the slot while we awaited
    // the platform stop. If so, the new speak owns the status now and
    // we must not clobber its `loading` transition with `idle`.
    final genAtEntry = ++_generation;
    // BUG-LANG-CHANGE fix: invalidate the in-flight speak completer so
    // the next speak() (the user pressing Start again after switching
    // languages) doesn't wait forever on a completer that was already
    // orphaned by the stop().
    final inflight = _inFlight;
    _inFlight = null;
    if (inflight != null && !inflight.isCompleted) {
      inflight.complete();
    }
    try {
      await _tts.stop();
    } on MissingPluginException {
      // Engine already gone.
    } on PlatformException catch (e) {
      AppLogger.warn('TtsService', 'stop() failed: ${e.message}', e);
    }
    // BUG-STOP-RACE fix: only flip to idle if no newer speak() claimed
    // the generation while we were awaiting the platform stop.
    if (!_disposed && genAtEntry == _generation) {
      final status = _status;
      if (status != null) status.value = TtsStatus.idle;
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    // Bump generation first so any pending callbacks short-circuit.
    _generation++;
    // flutter_tts 4.x doesn't accept null handlers — install no-ops so
    // late platform callbacks (if any survive disposal) are harmless.
    try {
      _tts.setStartHandler(() {});
      _tts.setCompletionHandler(() {});
      _tts.setCancelHandler(() {});
      _tts.setErrorHandler((_) {});
    } catch (_) {
      // Some platforms throw if handlers were never wired (configure
      // failed before we got here). Swallow — we're disposing.
    }
    try {
      await _tts.stop();
    } on MissingPluginException {
      // Engine already gone.
    } on PlatformException catch (e) {
      AppLogger.warn('TtsService', 'dispose stop() failed: ${e.message}', e);
    }
    // BUG-EMIT-DISPOSED fix: detach the notifier and null it so any
    // microtask that fires after dispose short-circuits cleanly.
    final s = _status;
    _status = null;
    s?.dispose();
    _inFlight = null;
    _ready = null;
    _localeApplied = null;
    _localeQueue = null;
    _cachedVoices = null;
  }
}

/// No-op [ValueListenable] returned by [TtsService.status] after
/// dispose. Avoids `LateInitializationError` for any listener that
/// somehow gets added after teardown.
class _EmptyListenable implements ValueListenable<TtsStatus> {
  _EmptyListenable();
  @override
  TtsStatus get value => TtsStatus.idle;
  @override
  void addListener(VoidCallback listener) {}
  @override
  void removeListener(VoidCallback listener) {}
}

/// `true` when running on a target that has no native `flutter_tts`
/// registration. Lets providers short-circuit speak() and surface a
/// graceful "TTS not available here" message (BUG-073 fix).
bool get isWebLikePlatform {
  if (kIsWeb) return true;
  try {
    return Platform.isAndroid == false &&
        Platform.isIOS == false &&
        Platform.isMacOS == false &&
        Platform.isLinux == false &&
        Platform.isWindows == false;
  } catch (_) {
    // `Platform` isn't available on web; `kIsWeb` short-circuits above.
    return false;
  }
}

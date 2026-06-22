import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../core/errors/story_failure.dart';
import '../core/logging/app_logger.dart';
import '../domain/entities/tts_status.dart';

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
class TtsService {
  TtsService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  final ValueNotifier<TtsStatus> _status =
      ValueNotifier<TtsStatus>(TtsStatus.idle);

  /// Cached configuration future. Re-initialized lazily if `_configure`
  /// has previously failed (BUG-040 fix).
  Future<void>? _ready;

  /// Tracks completion of the most recent `setLocale()` call so `speak()`
  /// can guarantee the engine is using the user's preferred language
  /// before it starts the first narration (BUG-046 fix).
  Future<bool>? _localeApplied;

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

  /// Resolves once the engine is fully configured and handlers are wired.
  Future<void> get ready => _ensureReady();

  /// `true` after configuration has succeeded. Lets providers gate UI on
  /// "we know the engine is alive" without re-running `ready`.
  bool get isConfigured => _configured;

  ValueListenable<TtsStatus> get status => _status;

  Future<void> _ensureReady() {
    return _ready ??= _configure();
  }

  Future<void> _configure() async {
    try {
      await _tts.awaitSpeakCompletion(true);
      // Don't force a language — let the engine pick the system default
      // so Hindi / Tamil / Bengali devices work out of the box (BUG-016).
      // Users / callers can override via [setLocale].
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.05);
      await _tts.setVolume(1.0);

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
      if (!_disposed) _status.value = TtsStatus.error;
      AppLogger.error('TtsService', 'configure failed', e, st);
      rethrow;
    }
  }

  /// Optionally override the spoken language. Pass null to use the
  /// platform default (recommended).
  ///
  /// Returns `true` when the engine accepted the locale, `false` when
  /// the platform rejected it (no voice installed, missing engine).
  /// The result is recorded in `_localeApplied` so the next `speak()`
  /// can await it (BUG-046 / BUG-057 fix).
  Future<bool> setLocale(String? bcp47) async {
    if (_disposed) return false;
    final completer = Completer<bool>();
    _localeApplied = completer.future;
    try {
      await _ensureReady();
      if (bcp47 == null || bcp47.isEmpty) {
        completer.complete(true);
        return true;
      }
      try {
        await _tts.setLanguage(bcp47);
        completer.complete(true);
        return true;
      } on PlatformException catch (e) {
        // BUG-057 fix: log loudly, mark the locale as failed, and let
        // the UI degrade to a friendly error message.
        AppLogger.warn(
          'TtsService',
          'setLocale("$bcp47") failed: ${e.code} ${e.message}',
          e,
        );
        completer.complete(false);
        return false;
      } on MissingPluginException catch (e) {
        // BUG-073 fix: Web platform has no flutter_tts. Surface as a
        // locale failure so the UI can show "TTS unavailable".
        AppLogger.warn('TtsService', 'setLocale: no plugin registered', e);
        completer.complete(false);
        return false;
      }
    } catch (e, st) {
      AppLogger.error('TtsService', 'setLocale crashed', e, st);
      completer.complete(false);
      return false;
    }
  }

  /// Only commit a status transition if [next] belongs to the current
  /// generation. Older generations represent stale `speak()` invocations
  /// whose platform callbacks must not be allowed to drive UI state.
  void _emitIfCurrent(TtsStatus next) {
    if (_disposed) return; // BUG-008 fix.
    final gen = _generation;
    // Schedule the assignment on the next microtask so we don't mutate
    // the notifier synchronously from inside an engine callback chain.
    scheduleMicrotask(() {
      if (_disposed) return; // BUG-008 fix: re-check after the microtask hop.
      if (gen != _generation) return;
      _status.value = next;
    });
  }

  /// Speak [text]. Returns after the engine has accepted the request.
  ///
  /// Throws [TtsFailure] on engine error so upstream typed catches work.
  ///
  /// Awaits any pending [setLocale] before speaking so the first story
  /// is in the user's language (BUG-046 fix).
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

    // Single-flight gate: if a previous speak is in-flight, wait for it.
    final previous = _inFlight;
    final completer = Completer<void>();
    _inFlight = completer;
    if (previous != null) {
      try {
        await previous.future;
      } catch (_) {
        // Previous speak failed; we still proceed with the new one.
      }
    }

    final gen = ++_generation;
    if (!_disposed) _status.value = TtsStatus.loading;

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
      if (gen == _generation && !_disposed) _status.value = TtsStatus.error;
      AppLogger.error('TtsService', 'speak failed: ${e.message}', e);
      throw TtsFailure('Speak failed: ${e.message}');
    } catch (e, st) {
      if (gen == _generation && !_disposed) _status.value = TtsStatus.error;
      AppLogger.error('TtsService', 'speak failed', e, st);
      throw TtsFailure('Speak failed: $e');
    } finally {
      if (_inFlight == completer) _inFlight = null;
      if (!completer.isCompleted) completer.complete();
    }
  }

  Future<void> stop() async {
    final previousGen = _generation;
    _generation = previousGen + 1; // invalidate any in-flight callbacks
    try {
      await _tts.stop();
    } on MissingPluginException {
      // Engine already gone.
    } on PlatformException catch (e) {
      AppLogger.warn('TtsService', 'stop() failed: ${e.message}', e);
    }
    if (!_disposed) _status.value = TtsStatus.idle;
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
    _status.dispose();
    _inFlight = null;
    _ready = null;
    _localeApplied = null;
  }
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

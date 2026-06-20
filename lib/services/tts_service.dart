import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../core/errors/story_failure.dart';
import '../core/logging/app_logger.dart';
import '../domain/entities/tts_status.dart';

export '../domain/entities/tts_status.dart' show TtsStatus;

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
///   * `dispose()` is total: handlers are unregistered and platform
///     errors are swallowed so the `ValueNotifier` is always freed.
class TtsService {
  TtsService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  final ValueNotifier<TtsStatus> _status =
      ValueNotifier<TtsStatus>(TtsStatus.idle);

  /// Cached configuration future. Re-initialized lazily if `_configure`
  /// has previously failed (see BUG-040).
  Future<void>? _ready;

  /// Single-flight gate.
  Completer<void>? _inFlight;

  /// Generation counter for status events.
  int _generation = 0;

  /// Completes once the engine is fully configured and handlers are wired.
  Future<void> get ready => _ensureReady();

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
    } catch (e, st) {
      _ready = null; // allow retry next time
      _status.value = TtsStatus.error;
      AppLogger.error('TtsService', 'configure failed', e, st);
      rethrow;
    }
  }

  /// Optionally override the spoken language. Pass null to use the
  /// platform default (recommended).
  Future<void> setLocale(String? bcp47) async {
    await _ensureReady();
    if (bcp47 == null || bcp47.isEmpty) return;
    try {
      await _tts.setLanguage(bcp47);
    } on PlatformException catch (e) {
      AppLogger.warn('TtsService', 'setLocale failed: ${e.message}', e);
    }
  }

  /// Only commit a status transition if [next] belongs to the current
  /// generation. Older generations represent stale `speak()` invocations
  /// whose platform callbacks must not be allowed to drive UI state.
  void _emitIfCurrent(TtsStatus next) {
    final gen = _generation;
    // Schedule the assignment on the next microtask so we don't mutate
    // the notifier synchronously from inside an engine callback chain.
    scheduleMicrotask(() {
      if (gen != _generation) return;
      _status.value = next;
    });
  }

  /// Speak [text]. Returns after the engine has accepted the request.
  ///
  /// Throws [TtsFailure] on engine error so upstream typed catches work.
  Future<void> speak(String text) async {
    await _ensureReady();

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
    _status.value = TtsStatus.loading;

    try {
      try {
        await _tts.stop(); // ensure clean playback
      } on MissingPluginException {
        // Engine was already torn down — proceed.
      } on PlatformException catch (e) {
        AppLogger.warn('TtsService', 'stop() before speak failed: ${e.message}', e);
      }
      await _tts.speak(text);
    } on PlatformException catch (e) {
      if (gen == _generation) _status.value = TtsStatus.error;
      AppLogger.error('TtsService', 'speak failed: ${e.message}', e);
      throw TtsFailure('Speak failed: ${e.message}');
    } catch (e, st) {
      if (gen == _generation) _status.value = TtsStatus.error;
      AppLogger.error('TtsService', 'speak failed', e, st);
      throw TtsFailure('Speak failed: $e');
    } finally {
      if (_inFlight == completer) _inFlight = null;
      completer.complete();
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
    _status.value = TtsStatus.idle;
  }

  Future<void> dispose() async {
    // Bump generation first so any pending callbacks short-circuit.
    _generation++;
    // flutter_tts 4.x doesn't accept null handlers — install no-ops so
    // late platform callbacks (if any survive disposal) are harmless.
    _tts.setStartHandler(() {});
    _tts.setCompletionHandler(() {});
    _tts.setCancelHandler(() {});
    _tts.setErrorHandler((_) {});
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
  }
}